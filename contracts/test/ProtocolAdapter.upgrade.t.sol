// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Ownable} from "@openzeppelin-contracts-5.7.0/access/Ownable.sol";
import {Pausable} from "@openzeppelin-contracts-5.7.0/utils/Pausable.sol";
import {DeployRiscZeroContractsMock} from "anoma-risc0-deployments-2.0.1/test/script/DeployRiscZeroContractsMock.s.sol";
import {Test, Vm} from "forge-std-1.17.0/src/Test.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {UnsafeUpgrades, Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";
import {IRiscZeroVerifier} from "risc0-risc0-ethereum-3.1.0/contracts/src/IRiscZeroVerifier.sol";
import {
    RiscZeroVerifierEmergencyStop
} from "risc0-risc0-ethereum-3.1.0/contracts/src/RiscZeroVerifierEmergencyStop.sol";
import {RiscZeroVerifierRouter} from "risc0-risc0-ethereum-3.1.0/contracts/src/RiscZeroVerifierRouter.sol";
import {RiscZeroMockVerifier} from "risc0-risc0-ethereum-3.1.0/contracts/src/test/RiscZeroMockVerifier.sol";

import {DeployProtocolAdapterImplementation} from "../script/DeployProtocolAdapterImplementation.s.sol";
import {IProtocolAdapter} from "../src/interfaces/IProtocolAdapter.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {TxGen} from "./libs/TxGen.sol";
import {ProtocolAdapterResumableMock} from "./mocks/ProtocolAdapterResumable.m.sol";

contract ProtocolAdapterUpgradeTest is Test {
    using TxGen for Vm;

    address internal constant _OWNER = address(uint160(1));
    address internal constant _UNAUTHORIZED_CALLER = address(uint160(2));
    bytes4 internal constant _NEW_VERIFIER_SELECTOR = bytes4(0xdeadbeef);

    RiscZeroVerifierRouter internal _router;
    RiscZeroVerifierEmergencyStop internal _emergencyStop;
    RiscZeroMockVerifier internal _verifier;
    ProtocolAdapter internal _pa;

    function setUp() public {
        (_router, _emergencyStop, _verifier) = new DeployRiscZeroContractsMock().run();

        Options memory opts;
        opts.constructorData = abi.encode(_router, _verifier.SELECTOR());

        _pa = ProtocolAdapter(
            Upgrades.deployUUPSProxy(
                "out/ProtocolAdapter.sol/ProtocolAdapter.json",
                abi.encodeCall(ProtocolAdapter.initialize, (_OWNER)),
                opts
            )
        );
    }

    function test_upgrade_allows_replacing_the_risc_zero_verifier_selector_after_an_emergency_stop() public {
        // Execute a transaction proven against the old verifier.
        (IProtocolAdapter.Transaction memory oldTxn, bytes32 nonce) =
            vm.transaction({mockVerifier: _verifier, nonce: 0, actionCount: 1, consumedCount: 1, createdCount: 1});
        _pa.execute(oldTxn);

        bytes32 latestRootBeforeUpgrade = _pa.latestCommitmentTreeRoot();
        uint256 commitmentCountBeforeUpgrade = _pa.commitmentCount();

        // The old verifier gets stopped, halting the protocol adapter.
        vm.prank(_emergencyStop.owner());
        _emergencyStop.estop();

        assertTrue(_pa.riscZeroVerifierPaused(), "the verifier of the PA should be paused");

        // A fresh transaction proven against the stopped verifier reverts on proof verification. A fresh
        // transaction is needed because the state transition — rejecting the replayed nullifiers of `oldTxn` —
        // precedes proof verification.
        (IProtocolAdapter.Transaction memory secondOldTxn,) =
            vm.transaction({mockVerifier: _verifier, nonce: nonce, actionCount: 1, consumedCount: 1, createdCount: 1});
        vm.expectRevert(Pausable.EnforcedPause.selector, address(_emergencyStop));
        _pa.execute(secondOldTxn);

        // Deploy a new verifier and register it on the router under a new selector.
        RiscZeroMockVerifier newVerifier = new RiscZeroMockVerifier(_NEW_VERIFIER_SELECTOR);
        RiscZeroVerifierEmergencyStop newEmergencyStop =
            new RiscZeroVerifierEmergencyStop(IRiscZeroVerifier(address(newVerifier)), address(this));

        vm.prank(_router.owner());
        _router.addVerifier({selector: _NEW_VERIFIER_SELECTOR, verifier: newEmergencyStop});

        // Upgrade the proxy to an implementation bound to the new selector. `UnsafeUpgrades` is used because the
        // upgrade-safety validator rejects same-contract storage layout references and the implementation source
        // is unchanged (it is already validated during the proxy deployment in `setUp`).
        address newImplementation = address(new ProtocolAdapter(address(_router), _NEW_VERIFIER_SELECTOR));

        UnsafeUpgrades.upgradeProxy(
            address(_pa), newImplementation, new DeployProtocolAdapterImplementation().INITIALIZATION_DATA(), _OWNER
        );

        // The new selector is in place and the protocol adapter is operational again.
        assertEq(_pa.RISC_ZERO_VERIFIER_SELECTOR(), _NEW_VERIFIER_SELECTOR, "the new selector should be in place");
        assertFalse(_pa.riscZeroVerifierPaused(), "the new verifier should not be paused");

        // The protocol adapter state survived the upgrade.
        assertEq(_pa.latestCommitmentTreeRoot(), latestRootBeforeUpgrade, "the latest root should survive the upgrade");
        assertEq(_pa.commitmentCount(), commitmentCountBeforeUpgrade, "the commitment count should survive the upgrade");

        // Transactions proven against the new verifier execute.
        (IProtocolAdapter.Transaction memory newTxn,) = vm.transaction({
            mockVerifier: newVerifier, nonce: bytes32(uint256(1000)), actionCount: 1, consumedCount: 1, createdCount: 1
        });
        _pa.execute(newTxn);

        // Proofs generated for the old verifier selector are rejected. The transaction with unconsumed
        // nullifiers is used so that the selector check is reached.
        vm.expectRevert(
            abi.encodeWithSelector(
                ProtocolAdapter.RiscZeroVerifierSelectorMismatch.selector, _NEW_VERIFIER_SELECTOR, _verifier.SELECTOR()
            ),
            address(_pa)
        );
        _pa.execute(secondOldTxn);
    }

    /// @dev The upgrade and the reinitializer run in one transaction, so no block passes in which the new
    /// implementation is live but still paused.
    function test_upgrade_lifts_the_pause_in_the_same_transaction() public {
        // Execute a transaction while the protocol adapter is operational.
        (IProtocolAdapter.Transaction memory txnBeforePause, bytes32 nonce) =
            vm.transaction({mockVerifier: _verifier, nonce: 0, actionCount: 1, consumedCount: 1, createdCount: 1});
        _pa.execute(txnBeforePause);

        bytes32 latestRootBeforePause = _pa.latestCommitmentTreeRoot();
        uint256 commitmentCountBeforePause = _pa.commitmentCount();

        // The owner pauses the protocol adapter.
        vm.prank(_OWNER);
        _pa.pause();

        assertTrue(_pa.paused(), "PA should be paused");

        // Execution is halted. The `whenNotPaused` modifier rejects the transaction before it touches any state, so
        // this very transaction can be replayed once the pause is lifted.
        (IProtocolAdapter.Transaction memory txnAfterPause,) =
            vm.transaction({mockVerifier: _verifier, nonce: nonce, actionCount: 1, consumedCount: 1, createdCount: 1});

        vm.expectRevert(Pausable.EnforcedPause.selector, address(_pa));
        _pa.execute(txnAfterPause);

        // Upgrade to a new implementation and lift the pause in the same transaction, by passing the reinitializer
        // as the upgrade call data.
        Options memory opts;
        opts.constructorData = abi.encode(_router, _verifier.SELECTOR());

        Upgrades.upgradeProxy({
            proxy: address(_pa),
            contractName: "ProtocolAdapterResumable.m.sol:ProtocolAdapterResumableMock",
            data: abi.encodeCall(ProtocolAdapterResumableMock.reinitialize, ()),
            opts: opts,
            tryCaller: _OWNER
        });

        // The protocol adapter is operational again.
        assertFalse(_pa.paused(), "PA should be unpaused after the upgrade");

        // The protocol adapter state survived the upgrade.
        assertEq(_pa.latestCommitmentTreeRoot(), latestRootBeforePause, "the latest root should survive the upgrade");
        assertEq(_pa.commitmentCount(), commitmentCountBeforePause, "the commitment count should survive the upgrade");

        // The transaction that was rejected while paused now settles.
        _pa.execute(txnAfterPause);

        assertEq(_pa.commitmentCount(), commitmentCountBeforePause + 1, "the replayed transaction should settle");
    }

    function test_upgrade_with_the_initialization_data_reverts_if_the_router_has_no_verifier_for_the_selector() public {
        address newImplementation = address(new ProtocolAdapter(address(_router), _NEW_VERIFIER_SELECTOR));
        bytes memory initializationData = new DeployProtocolAdapterImplementation().INITIALIZATION_DATA();

        vm.prank(_OWNER);
        vm.expectRevert(
            abi.encodeWithSelector(RiscZeroVerifierRouter.SelectorUnknown.selector, _NEW_VERIFIER_SELECTOR),
            address(_router)
        );
        _pa.upgradeToAndCall(newImplementation, initializationData);
    }

    function test_upgrade_with_the_initialization_data_reverts_if_the_verifier_is_stopped() public {
        address newImplementation = address(new ProtocolAdapter(address(_router), _verifier.SELECTOR()));
        bytes memory initializationData = new DeployProtocolAdapterImplementation().INITIALIZATION_DATA();

        vm.prank(_emergencyStop.owner());
        _emergencyStop.estop();

        vm.prank(_OWNER);
        vm.expectRevert(ProtocolAdapter.RiscZeroVerifierPaused.selector, address(_pa));
        _pa.upgradeToAndCall(newImplementation, initializationData);
    }

    function test_upgrade_reverts_if_the_caller_is_not_the_owner() public {
        ProtocolAdapter newImplementation = new ProtocolAdapter(address(_router), _NEW_VERIFIER_SELECTOR);

        vm.prank(_UNAUTHORIZED_CALLER);
        vm.expectRevert(
            abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, _UNAUTHORIZED_CALLER), address(_pa)
        );
        _pa.upgradeToAndCall(address(newImplementation), "");
    }
}
