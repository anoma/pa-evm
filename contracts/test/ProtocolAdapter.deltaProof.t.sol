// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ECDSA} from "@openzeppelin-contracts-5.7.0/utils/cryptography/ECDSA.sol";
import {DeployRiscZeroContractsMock} from "anoma-risc0-deployments-3.0.0/test/script/DeployRiscZeroContractsMock.s.sol";
import {EllipticCurve} from "elliptic-curve-solidity-0.2.5/contracts/EllipticCurve.sol";
import {Test, Vm} from "forge-std-1.17.0/src/Test.sol";
import {Options} from "openzeppelin-foundry-upgrades-0.4.4/src/Options.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades-0.4.4/src/Upgrades.sol";
import {RiscZeroVerifierRouter} from "risc0-risc0-ethereum-3.2.0/contracts/src/RiscZeroVerifierRouter.sol";
import {RiscZeroMockVerifier} from "risc0-risc0-ethereum-3.2.0/contracts/src/test/RiscZeroMockVerifier.sol";

import {IProtocolAdapter} from "../src/interfaces/IProtocolAdapter.sol";
import {DeltaProof} from "../src/libs/DeltaProof.sol";
import {ProtocolAdapter} from "../src/ProtocolAdapter.sol";
import {DeltaGen} from "./libs/DeltaGen.sol";
import {TxGen} from "./libs/TxGen.sol";

/// @dev In these tests, the signer knows no value commitment randomness that makes the delta a commitment to zero.
/// It picks the signature first, and then the randomness that makes the signature recover to the delta. This gives
/// a valid proof only for a hash that is fixed before the randomness.
contract ProtocolAdapterDeltaProofTest is Test {
    using TxGen for Vm;

    address internal constant _OWNER = address(uint160(1));
    uint256 internal constant _N = DeltaGen.SECP256K1_ORDER;

    RiscZeroVerifierRouter internal _router;
    RiscZeroMockVerifier internal _mockVerifier;
    ProtocolAdapter internal _mockPa;

    function setUp() public {
        (_router,, _mockVerifier) = new DeployRiscZeroContractsMock().run();

        Options memory opts;
        opts.constructorData = abi.encode(_router, _mockVerifier.SELECTOR());

        _mockPa = ProtocolAdapter(
            Upgrades.deployUUPSProxy(
                "out/ProtocolAdapter.sol/ProtocolAdapter.json",
                abi.encodeCall(ProtocolAdapter.initialize, (_OWNER)),
                opts
            )
        );
    }

    function testFuzz_execute_reverts_if_an_unbalanced_delta_is_fitted_to_a_signature_over_the_action_tree_roots(
        uint256 imbalance,
        uint256 a,
        uint256 b
    ) public {
        IProtocolAdapter.Transaction memory txn = _transaction();

        _expectExecuteToRevertForAFittedDelta({
            txn: txn,
            fittedHash: keccak256(abi.encodePacked(TxGen.actionTreeRoots(txn))),
            imbalance: imbalance,
            a: a,
            b: b
        });
    }

    function testFuzz_execute_reverts_if_an_unbalanced_delta_is_fitted_to_a_signature_over_another_delta(
        uint256 imbalance,
        uint256 a,
        uint256 b
    ) public {
        imbalance = bound(imbalance, 1, _N - 1);
        IProtocolAdapter.Transaction memory txn = _transaction();

        // The delta without randomness is known before the signature.
        bytes32 fittedHash = DeltaProof.computeMessageHash({
            actionTreeRoots: TxGen.actionTreeRoots(txn),
            transactionDelta: DeltaGen.generateInstanceFromPreDelta({vm: vm, preDelta: imbalance})
        });

        _expectExecuteToRevertForAFittedDelta({txn: txn, fittedHash: fittedHash, imbalance: imbalance, a: a, b: b});
    }

    /// @dev Replaces the unit delta of the transaction by an unbalanced one, with a signature over `fittedHash` that
    /// recovers to it.
    function _expectExecuteToRevertForAFittedDelta(
        IProtocolAdapter.Transaction memory txn,
        bytes32 fittedHash,
        uint256 imbalance,
        uint256 a,
        uint256 b
    ) internal {
        imbalance = bound(imbalance, 1, _N - 1);
        a = bound(a, 1, _N - 1);
        b = bound(b, 1, _N - 1);

        // The signature point R = a * V + b * G, for the imbalance V = imbalance * G.
        uint256 signatureScalar = addmod(mulmod(a, imbalance, _N), b, _N);
        vm.assume(signatureScalar != 0);
        IProtocolAdapter.Delta memory signaturePoint =
            DeltaGen.generateInstanceFromPreDelta({vm: vm, preDelta: signatureScalar});
        uint256 r = signaturePoint.x;
        vm.assume(r != 0 && r < _N);

        uint256 s = mulmod(r, EllipticCurve.invMod(a, _N), _N);
        uint8 v = uint8(27 + (signaturePoint.y & 1));
        if (s > _N / 2) {
            s = _N - s;
            v = v == 27 ? 28 : 27;
        }
        bytes memory proof = abi.encodePacked(r, s, v);

        // The randomness b / a - hash / r makes the signature recover to V + randomness * G.
        uint256 randomness = addmod(
            mulmod(b, EllipticCurve.invMod(a, _N), _N),
            _N - mulmod(uint256(fittedHash) % _N, EllipticCurve.invMod(r, _N), _N),
            _N
        );
        uint256 preDelta = addmod(imbalance, randomness, _N);
        vm.assume(preDelta != 0);
        IProtocolAdapter.Delta memory unbalancedDelta =
            DeltaGen.generateInstanceFromPreDelta({vm: vm, preDelta: preDelta});

        assertEq(
            ECDSA.recover(fittedHash, proof),
            DeltaProof.toAccount(unbalancedDelta),
            "the signature over the fitted hash must recover to the unbalanced delta"
        );

        txn.actions[0].unitDelta = unbalancedDelta;
        txn.deltaProof = proof;
        txn = TxGen.transactionAggregation({
            mockVerifier: _mockVerifier, txn: txn, kindTreeRoot: _mockPa.EMPTY_KIND_TREE_ROOT()
        });

        vm.expectPartialRevert(DeltaProof.DeltaMismatch.selector);
        _mockPa.execute(txn);
    }

    function _transaction() internal returns (IProtocolAdapter.Transaction memory txn) {
        (txn,) = vm.transaction({
            mockVerifier: _mockVerifier, nonce: bytes32(uint256(1)), actionCount: 1, consumedCount: 1, createdCount: 1
        });
    }
}
