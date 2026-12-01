// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { IPayable } from "@reactive/src/interfaces/IPayable.sol";
import { AbstractCallback } from "@reactive/src/base/AbstractCallback.sol";

/// @title AutoSaverVault
/// @notice Destination (callback) contract for "Vault Saver" on Reactive Lasna.
///         The saver deposits lREACT once and configures a fixed amount plus a
///         savings address. Every time the paired reactive contract fires, the
///         network's callback proxy calls `sweep()` here and the vault moves
///         `amountPerSave` to the savings address — no server, no keeper, no
///         further action from the user. Set it and forget it.
/// @dev Callback authentication follows the Reactive docs exactly: the call must
///      come through the callback proxy (`onlyServiceProvider`) and the injected
///      sender address must be our reactive contract (`onlyCallbackSender`).
///      On Lasna the callback proxy is the system contract itself
///      (0x8888888888888888888888888888888888888888), which also bills this
///      contract for callback execution in lREACT — keep it funded.
contract AutoSaverVault is AbstractCallback {
    address public saver;
    address public savingsAddress;
    uint256 public amountPerSave;
    uint256 public totalSaved;
    uint256 public savesExecuted;

    event Configured(address indexed saver, address indexed savingsAddress, uint256 amountPerSave);
    event Deposited(address indexed from, uint256 amount);
    event Saved(uint256 amount, address indexed to, uint256 remainingBalance);
    event SkippedLowBalance(uint256 balance, uint256 amountPerSave);
    event Withdrawn(address indexed to, uint256 amount);

    error NotSaver();
    error ZeroAmount();
    error InsufficientBalance();

    modifier onlySaver() {
        if (msg.sender != saver) revert NotSaver();
        _;
    }

    /// @param callbackProxy_ The Lasna callback proxy (the system contract).
    /// @param callbackSender_ The AutoSaverReactive contract allowed to trigger sweeps.
    /// @param savingsAddress_ Where each periodic save is sent.
    /// @param amountPerSave_ Fixed amount moved on every sweep.
    constructor(
        IPayable callbackProxy_,
        address callbackSender_,
        address savingsAddress_,
        uint256 amountPerSave_
    ) payable AbstractCallback(callbackProxy_, callbackSender_) {
        saver = msg.sender;
        savingsAddress = savingsAddress_;
        amountPerSave = amountPerSave_;
        emit Configured(saver, savingsAddress_, amountPerSave_);
    }

    /// @notice Deposit lREACT into the vault. This balance is what gets saved
    ///         from, drip by drip, on every reactive tick.
    function deposit() external payable {
        if (msg.value == 0) revert ZeroAmount();
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Update the savings plan. Only the saver can change it.
    function configure(address savingsAddress_, uint256 amountPerSave_) external onlySaver {
        savingsAddress = savingsAddress_;
        amountPerSave = amountPerSave_;
        emit Configured(saver, savingsAddress_, amountPerSave_);
    }

    /// @notice Emergency exit: the saver can always pull everything back.
    function withdrawAll() external onlySaver {
        uint256 balance = address(this).balance;
        if (balance == 0) revert InsufficientBalance();
        (bool ok,) = saver.call{ value: balance }("");
        require(ok, "withdraw failed");
        emit Withdrawn(saver, balance);
    }

    /// @notice Settles outstanding callback debt from this contract's balance.
    function coverDebt() external {
        _coverDebt();
    }

    /// @notice The callback entry point. Called by the Lasna callback proxy when
    ///         AutoSaverReactive requests it; the first argument is overwritten
    ///         by the network with the reactive contract's address.
    /// @dev Never reverts on low balance: a failed callback is still billed, so
    ///      we record the skip and return cleanly instead.
    function sweep(address reactive_) external onlyServiceProvider onlyCallbackSender(reactive_) {
        uint256 balance = address(this).balance;
        if (amountPerSave == 0 || balance < amountPerSave) {
            emit SkippedLowBalance(balance, amountPerSave);
            return;
        }
        (bool ok,) = savingsAddress.call{ value: amountPerSave }("");
        if (!ok) {
            emit SkippedLowBalance(balance, amountPerSave);
            return;
        }
        totalSaved += amountPerSave;
        savesExecuted++;
        emit Saved(amountPerSave, savingsAddress, address(this).balance);
    }
}
