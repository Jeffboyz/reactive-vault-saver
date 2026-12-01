// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { ISystemContract } from "@reactive/src/interfaces/ISystemContract.sol";
import { IReactive } from "@reactive/src/interfaces/IReactive.sol";
import { AbstractReactive } from "@reactive/src/base/AbstractReactive.sol";

/// @title AutoSaverReactive
/// @notice Reactive contract for "Vault Saver" (Reactive Omni Buildathon, track
///         "Set It and Forget It"). It subscribes to the Lasna testnet CRON events
///         emitted by the legacy system contract and, on every tick, requests a
///         callback to the AutoSaverVault on Lasna itself, which then moves the
///         saver's fixed amount into their savings address. Set it once, forget it.
/// @dev Cron100 fires roughly every 100 blocks (~2 minutes on Lasna) which keeps
///      the demo loop fast and visible. A production deployment would subscribe
///      to Cron10000 (~3 hours) or a daily equivalent instead. The owner can
///      pause/resume the subscription at any time.
contract AutoSaverReactive is AbstractReactive {
    /// @notice Legacy system contract that emits Cron events (see Reactive docs).
    address internal constant LEGACY_SYSTEM_ADDR = 0x0000000000000000000000000000000000fffFfF;

    /// @notice topic0 of `Cron100(uint256 number)` — fires every 100 blocks.
    uint256 internal constant CRON100_TOPIC_0 =
        0xb49937fb8970e19fd46d48f7e3fb00d659deac0347f79cd7cb542f0fc1503c70;

    /// @notice Gas limit forwarded to the destination callback.
    uint64 private constant CALLBACK_GAS_LIMIT = 1000000;

    address public owner;
    address public recipient;
    bool public active;
    uint256 public ticksSeen;
    uint256 public callbacksRequested;

    event RecipientSet(address indexed recipient);
    event Paused();
    event Resumed();
    event SaveRequested(uint256 indexed tickBlock, address indexed recipient);

    error NotOwner();
    error RecipientNotSet();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    /// @notice Deploys the reactive contract and subscribes to Cron100 on Lasna.
    /// @dev Payable so the contract can be funded at deployment; reactive
    ///      transactions are billed to this contract's balance.
    constructor() payable {
        owner = msg.sender;
        active = true;
        _subscribeCron();
    }

    function _subscribeCron() internal {
        SYSTEM.subscribe(
            block.chainid,
            LEGACY_SYSTEM_ADDR,
            CRON100_TOPIC_0,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE
        );
    }

    function _unsubscribeCron() internal {
        SYSTEM.unsubscribe(
            block.chainid,
            LEGACY_SYSTEM_ADDR,
            CRON100_TOPIC_0,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE
        );
    }

    /// @notice Sets the vault that receives the periodic save callbacks.
    /// @dev Deployment order (per Reactive docs): reactive contract first,
    ///      callback contract second, then this setter.
    function setRecipient(address recipient_) external onlyOwner {
        recipient = recipient_;
        emit RecipientSet(recipient_);
    }

    /// @notice Pauses the automation (unsubscribes from Cron events).
    function pause() external onlyOwner {
        if (active) {
            active = false;
            _unsubscribeCron();
            emit Paused();
        }
    }

    /// @notice Resumes the automation (settles any debt, then resubscribes).
    function resume() external onlyOwner {
        if (!active) {
            _coverDebt();
            active = true;
            _subscribeCron();
            emit Resumed();
        }
    }

    /// @notice Settles outstanding debt from this contract's own balance.
    function coverDebt() external {
        _coverDebt();
    }

    /// @inheritdoc IReactive
    function react(LogRecord memory log_) external onlySystem {
        if (log_.topic0 != CRON100_TOPIC_0) {
            // Not an event we act on; fall through silently (reverting would
            // still bill us and only emit ReactiveContractReverted).
            return;
        }
        ticksSeen++;
        if (!active || recipient == address(0)) {
            return;
        }

        // First payload argument MUST be an address placeholder: Reactive
        // Network overwrites the first 160 bits with this contract's address
        // so the vault can authenticate the callback sender.
        bytes memory payload = abi.encodeWithSignature("sweep(address)", address(0));

        SYSTEM.requestCallbackV_1_0(
            ISystemContract.CallbackConfiguration_V_1_0({
                chainId: block.chainid, // Lasna itself is a valid destination.
                recipient: recipient,
                gasLimit: CALLBACK_GAS_LIMIT,
                payload: payload
            })
        );
        callbacksRequested++;
        emit SaveRequested(log_.blockNumber, recipient);
    }
}
