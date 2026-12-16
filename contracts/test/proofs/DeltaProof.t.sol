// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ECDSA} from "@openzeppelin-contracts-5.7.0/utils/cryptography/ECDSA.sol";
import {EllipticCurve} from "elliptic-curve-solidity-0.2.5/contracts/EllipticCurve.sol";
import {Test} from "forge-std-1.17.0/src/Test.sol";

import {IProtocolAdapter} from "../../src/interfaces/IProtocolAdapter.sol";
import {DeltaProof} from "../../src/libs/DeltaProof.sol";

import {DeltaGen} from "../libs/DeltaGen.sol";

library DeltaFuzzing {
    struct InstanceInputsExceptKind {
        uint256 valueCommitmentRandomness;
        uint128 quantity;
        bool consumed;
    }

    /// @dev This function exposes `Delta.verify` for the fuzzer.
    function verify(
        bytes memory proof,
        IProtocolAdapter.Delta memory transactionDelta,
        bytes32[] memory actionTreeRoots
    ) public pure returns (bytes32 messageHash) {
        messageHash = DeltaProof.verify({
            proof: proof, transactionDelta: transactionDelta, actionTreeRoots: actionTreeRoots
        });
    }
}

contract DeltaProofTest is Test {
    using DeltaProof for IProtocolAdapter.Delta;
    using DeltaGen for DeltaGen.InstanceInputs[];
    using DeltaGen for DeltaGen.InstanceInputs;
    using DeltaGen for uint256;

    function testFuzz_add_adds_deltas(
        uint256 kind,
        DeltaFuzzing.InstanceInputsExceptKind memory input1,
        DeltaFuzzing.InstanceInputsExceptKind memory input2
    ) public {
        kind = bound(kind, 1, DeltaGen.SECP256K1_ORDER - 1);
        input1.valueCommitmentRandomness = bound(input1.valueCommitmentRandomness, 1, DeltaGen.SECP256K1_ORDER - 1);
        input2.valueCommitmentRandomness = bound(input2.valueCommitmentRandomness, 1, DeltaGen.SECP256K1_ORDER - 1);

        // Construct delta instance inputs from the above parameters
        DeltaGen.InstanceInputs memory deltaInputs1 = DeltaGen.InstanceInputs({
            kind: kind,
            quantity: input1.quantity,
            consumed: input1.consumed,
            valueCommitmentRandomness: input1.valueCommitmentRandomness
        });
        vm.assume(deltaInputs1.computePreDelta() != 0);
        DeltaGen.InstanceInputs memory deltaInputs2 = DeltaGen.InstanceInputs({
            kind: kind,
            quantity: input2.quantity,
            consumed: input2.consumed,
            valueCommitmentRandomness: input2.valueCommitmentRandomness
        });
        vm.assume(deltaInputs2.computePreDelta() != 0);

        // The expected summed delta is the curve point derived from the sum of the two pre-delta scalars: scalar
        // addition modulo the curve order matches point addition on the curve.
        uint256 expectedPreDelta =
            addmod(deltaInputs1.computePreDelta(), deltaInputs2.computePreDelta(), DeltaGen.SECP256K1_ORDER);
        vm.assume(expectedPreDelta != 0);

        // Generate a delta proof and instance from the above tags and preimage
        IProtocolAdapter.Delta memory instance1 = DeltaGen.generateInstance(vm, deltaInputs1);
        IProtocolAdapter.Delta memory instance2 = DeltaGen.generateInstance(vm, deltaInputs2);
        IProtocolAdapter.Delta memory expectedDelta = DeltaGen.generateInstanceFromPreDelta(vm, expectedPreDelta);

        // Verify that the deltas add correctly
        IProtocolAdapter.Delta memory computedDelta = DeltaProof.add(instance1, instance2);

        assertEq(computedDelta.x, expectedDelta.x, "computed delta x should match expected");
        assertEq(computedDelta.y, expectedDelta.y, "computed delta y should match expected");
    }

    function testFuzz_verify_reverts_if_the_delta_is_non_zero(
        DeltaGen.InstanceInputs memory deltaInstanceInputs,
        bytes32[] memory actionTreeRoots
    ) public {
        deltaInstanceInputs.kind = bound(deltaInstanceInputs.kind, 1, DeltaGen.SECP256K1_ORDER - 1);
        deltaInstanceInputs.valueCommitmentRandomness =
            bound(deltaInstanceInputs.valueCommitmentRandomness, 1, DeltaGen.SECP256K1_ORDER - 1);

        // Ensure that the quantity and pre-delta are non-zero.
        vm.assume(DeltaGen.signedQuantityModOrder(deltaInstanceInputs.consumed, deltaInstanceInputs.quantity) != 0);
        vm.assume(deltaInstanceInputs.computePreDelta() != 0);

        // Generate a delta proof and the transaction delta from the above tags and preimage
        IProtocolAdapter.Delta memory transactionDelta = DeltaGen.generateInstance(vm, deltaInstanceInputs);

        // Construct delta proof inputs from the above parameters
        DeltaGen.ProofInputs memory deltaProofInputs = DeltaGen.ProofInputs({
            summedValueCommitmentRandomness: deltaInstanceInputs.valueCommitmentRandomness,
            actionTreeRoots: actionTreeRoots
        });
        bytes memory proof = DeltaGen.generateProof(vm, deltaProofInputs);

        address expected = transactionDelta.toAccount();
        address actual = ECDSA.recover(DeltaProof.computeMessageHash(actionTreeRoots, transactionDelta), proof);
        vm.expectRevert(abi.encodeWithSelector(DeltaProof.DeltaMismatch.selector, expected, actual));
        DeltaFuzzing.verify({proof: proof, transactionDelta: transactionDelta, actionTreeRoots: actionTreeRoots});
    }

    function testFuzz_verify_reverts_if_value_commitment_randomness_of_transaction_delta_and_proof_mismatch(
        uint256 kind,
        bool consumed,
        bytes32[] memory actionTreeRoots,
        uint256 valueCommitmentRandomness1,
        uint256 valueCommitmentRandomness2
    ) public {
        kind = bound(kind, 1, DeltaGen.SECP256K1_ORDER - 1);

        valueCommitmentRandomness1 = bound(valueCommitmentRandomness1, 1, DeltaGen.SECP256K1_ORDER - 1);
        valueCommitmentRandomness2 = bound(valueCommitmentRandomness2, 1, DeltaGen.SECP256K1_ORDER - 1);
        vm.assume(valueCommitmentRandomness1.modOrder() != valueCommitmentRandomness2.modOrder());

        DeltaGen.InstanceInputs memory deltaInputs = DeltaGen.InstanceInputs({
            kind: kind, quantity: 0, consumed: consumed, valueCommitmentRandomness: valueCommitmentRandomness1
        });
        vm.assume(deltaInputs.computePreDelta() != 0);
        IProtocolAdapter.Delta memory transactionDeltaRcv1 = DeltaGen.generateInstance(vm, deltaInputs);

        bytes memory proofRcv2 = DeltaGen.generateProof(
            vm,
            DeltaGen.ProofInputs({
                summedValueCommitmentRandomness: valueCommitmentRandomness2, actionTreeRoots: actionTreeRoots
            })
        );

        address expected = transactionDeltaRcv1.toAccount();
        address actual = ECDSA.recover(DeltaProof.computeMessageHash(actionTreeRoots, transactionDeltaRcv1), proofRcv2);
        vm.expectRevert(abi.encodeWithSelector(DeltaProof.DeltaMismatch.selector, expected, actual));
        DeltaFuzzing.verify({
            proof: proofRcv2, transactionDelta: transactionDeltaRcv1, actionTreeRoots: actionTreeRoots
        });
    }

    function testFuzz_verify_reverts_if_the_action_tree_roots_mismatch(
        uint256 kind,
        uint256 valueCommitmentRandomness,
        bool consumed,
        bytes32[] memory actionTreeRoots1,
        bytes32[] memory actionTreeRoots2
    ) public {
        kind = bound(kind, 1, DeltaGen.SECP256K1_ORDER - 1);
        valueCommitmentRandomness = bound(valueCommitmentRandomness, 1, DeltaGen.SECP256K1_ORDER - 1);

        DeltaGen.InstanceInputs memory deltaInputs = DeltaGen.InstanceInputs({
            kind: kind, quantity: 0, consumed: consumed, valueCommitmentRandomness: valueCommitmentRandomness
        });
        vm.assume(deltaInputs.computePreDelta() != 0);
        IProtocolAdapter.Delta memory transactionDelta = DeltaGen.generateInstance(vm, deltaInputs);

        // ECDSA reduces the signed hash modulo the curve order.
        vm.assume(
            uint256(DeltaProof.computeMessageHash(actionTreeRoots1, transactionDelta)).modOrder()
                != uint256(DeltaProof.computeMessageHash(actionTreeRoots2, transactionDelta)).modOrder()
        );

        bytes memory proofForRoots1 = DeltaGen.generateProof(
            vm,
            DeltaGen.ProofInputs({
                summedValueCommitmentRandomness: valueCommitmentRandomness, actionTreeRoots: actionTreeRoots1
            })
        );

        vm.expectPartialRevert(DeltaProof.DeltaMismatch.selector);
        DeltaFuzzing.verify({
            proof: proofForRoots1, transactionDelta: transactionDelta, actionTreeRoots: actionTreeRoots2
        });
    }

    function testFuzz_verify_passes_if_delta_is_zero(
        uint256 kind,
        uint256 valueCommitmentRandomness,
        bool consumed,
        bytes32[] memory actionTreeRoots
    ) public {
        kind = bound(kind, 1, DeltaGen.SECP256K1_ORDER - 1);
        valueCommitmentRandomness = bound(valueCommitmentRandomness, 1, DeltaGen.SECP256K1_ORDER - 1);

        // Construct delta instance inputs from the above parameters for quantity zero.
        DeltaGen.InstanceInputs memory deltaInstanceInputs = DeltaGen.InstanceInputs({
            kind: kind, quantity: 0, consumed: consumed, valueCommitmentRandomness: valueCommitmentRandomness
        });
        vm.assume(deltaInstanceInputs.computePreDelta() != 0);

        // Construct delta proof inputs from the above parameters
        DeltaGen.ProofInputs memory deltaProofInputs = DeltaGen.ProofInputs({
            summedValueCommitmentRandomness: valueCommitmentRandomness, actionTreeRoots: actionTreeRoots
        });

        // Generate the transaction delta from the above inputs
        IProtocolAdapter.Delta memory transactionDelta = DeltaGen.generateInstance(vm, deltaInstanceInputs);

        // Generate a delta proof from the above inputs
        bytes memory proof = DeltaGen.generateProof(vm, deltaProofInputs);

        // Verify that the generated delta proof is valid
        assertEq(
            DeltaFuzzing.verify({proof: proof, transactionDelta: transactionDelta, actionTreeRoots: actionTreeRoots}),
            DeltaProof.computeMessageHash(actionTreeRoots, transactionDelta),
            "verify should return the hash that the delta proof signs"
        );
    }

    function testFuzz_verify_passes_if_balanced_kind_and_quantity_pairs_accumulate_to_a_zero_delta(
        uint256 kind,
        DeltaFuzzing.InstanceInputsExceptKind[] memory fuzzerInputs,
        bytes32[] memory actionTreeRoots
    ) public {
        // Bound kind to valid range (non-zero, less than curve order)
        kind = bound(kind, 1, DeltaGen.SECP256K1_ORDER - 1);
        DeltaGen.InstanceInputs[] memory baseInputs = _getBoundedDeltaInstances(kind, fuzzerInputs);
        vm.assume(baseInputs.length > 0);

        // Create balanced pairs: for each input with quantity q, creates +q and -q entries
        // This guarantees the quantities sum to zero by construction
        (DeltaGen.InstanceInputs[] memory pairedInputs, uint256 totalRandomness) =
            DeltaGen.createBalancedPairs(baseInputs);

        // Ensure accumulated randomness is valid for proof generation
        totalRandomness = totalRandomness.modOrder();
        vm.assume(totalRandomness != 0);

        // Generate and accumulate delta instances
        IProtocolAdapter.Delta memory deltaAcc = DeltaProof.zero();
        for (uint256 i = 0; i < pairedInputs.length; i++) {
            // Normalize and validate each input
            pairedInputs[i].valueCommitmentRandomness = pairedInputs[i].valueCommitmentRandomness.modOrder();
            vm.assume(pairedInputs[i].computePreDelta() != 0);

            IProtocolAdapter.Delta memory resourceDelta = DeltaGen.generateInstance(vm, pairedInputs[i]);
            deltaAcc = deltaAcc.add(resourceDelta);
        }

        // Generate proof with the total accumulated randomness
        bytes memory proof = DeltaGen.generateProof(
            vm,
            DeltaGen.ProofInputs({summedValueCommitmentRandomness: totalRandomness, actionTreeRoots: actionTreeRoots})
        );

        // Verify: should succeed because quantities are balanced (sum to zero)
        DeltaFuzzing.verify({proof: proof, transactionDelta: deltaAcc, actionTreeRoots: actionTreeRoots});
    }

    function testFuzz_add_reverts_when_adding_a_non_curve_from_the_right(uint32 k, IProtocolAdapter.Delta memory rhs)
        public
    {
        // Ensure that `rhs` is not on the curve.
        vm.assume(
            !EllipticCurve.isOnCurve({
                _x: rhs.x, _y: rhs.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            })
        );

        // Generate a random point on the curve.
        IProtocolAdapter.Delta memory lhs =
            _mul({p: IProtocolAdapter.Delta({x: DeltaGen.SECP256K1_GX, y: DeltaGen.SECP256K1_GY}), k: k});
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: lhs.x, _y: lhs.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Left-hand side point must be on the curve."
        );

        // Attempt to add a point being not on the curve.
        vm.expectRevert(abi.encodeWithSelector(DeltaProof.PointNotOnCurve.selector, rhs), address(this));
        lhs.add(rhs);
    }

    function testFuzz_add_reverts_when_adding_zero_from_the_right(uint32 k) public {
        // Generate a random point on the curve.
        IProtocolAdapter.Delta memory lhs =
            _mul({p: IProtocolAdapter.Delta({x: DeltaGen.SECP256K1_GX, y: DeltaGen.SECP256K1_GY}), k: k});
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: lhs.x, _y: lhs.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Left-hand side point must be on the curve."
        );

        IProtocolAdapter.Delta memory zero = DeltaProof.zero();

        // Add the two points.
        vm.expectRevert(abi.encodeWithSelector(DeltaProof.PointNotOnCurve.selector, zero), address(this));
        lhs.add(zero);
    }

    function testFuzz_computeMessageHash_hashes_the_action_tree_roots_and_the_delta(
        bytes32[] memory actionTreeRoots,
        IProtocolAdapter.Delta memory transactionDelta
    ) public pure {
        assertEq(
            DeltaProof.computeMessageHash(actionTreeRoots, transactionDelta),
            keccak256(abi.encodePacked(actionTreeRoots, transactionDelta.x, transactionDelta.y)),
            "the message hash should be the hash of the action tree roots and the x and y of the delta"
        );
    }

    /// @dev The roots are the SHA-256 hashes of `golden-delta` and the index as a little-endian `uint64`, and the delta
    /// is the generator. The Solana delta verifier of the resource machine checks the same value.
    function test_computeMessageHash_matches_the_golden_value_of_the_resource_machine() public pure {
        bytes32[] memory actionTreeRoots = new bytes32[](4);
        actionTreeRoots[0] = 0x36c5bee0890fa34476676ebaf91a4ae8b197aeb2cb4a7f2a4e853ecaaf465ad2;
        actionTreeRoots[1] = 0x1e111c13128ed8f7e4fc01dd8e9a87b443717cb61a9f10d107196763822e6b73;
        actionTreeRoots[2] = 0x12c028999cf428aedb48d0835c95c3d7d2b93cbe03c9fb9d74a70249b9eafa8d;
        actionTreeRoots[3] = 0xec828d21dbbda51be685b8d0753444a317af63a2de21c120e7a5f42320f86688;

        assertEq(
            DeltaProof.computeMessageHash(
                actionTreeRoots, IProtocolAdapter.Delta({x: DeltaGen.SECP256K1_GX, y: DeltaGen.SECP256K1_GY})
            ),
            0x32d95c0d156447c2b0cf0b70183f7530caa9a7f3b78b7736ef92da32ba78ed7e,
            "the message hash should match the golden value of the resource machine"
        );
    }

    function testFuzz_computeMessageHash_differs_for_another_delta(
        bytes32[] memory actionTreeRoots,
        IProtocolAdapter.Delta memory transactionDelta,
        IProtocolAdapter.Delta memory otherTransactionDelta
    ) public pure {
        vm.assume(transactionDelta.x != otherTransactionDelta.x || transactionDelta.y != otherTransactionDelta.y);

        assertNotEq(
            DeltaProof.computeMessageHash(actionTreeRoots, transactionDelta),
            DeltaProof.computeMessageHash(actionTreeRoots, otherTransactionDelta),
            "another delta should give another message hash"
        );
    }

    function testFuzz_add_adding_zero_from_the_left_produces_a_curve_point(uint32 k) public pure {
        IProtocolAdapter.Delta memory zero = DeltaProof.zero();

        // Generate a random point on the curve.
        IProtocolAdapter.Delta memory rhs =
            _mul({p: IProtocolAdapter.Delta({x: DeltaGen.SECP256K1_GX, y: DeltaGen.SECP256K1_GY}), k: k});
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: rhs.x, _y: rhs.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Right-hand side point must be on the curve."
        );

        // Add the two points and check that the sum is a curve point.
        IProtocolAdapter.Delta memory sum = zero.add(rhs);
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: sum.x, _y: sum.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Sum must be on the curve."
        );
    }

    function testFuzz_add_adding_zero_from_the_left_is_the_identity_operation(uint32 k) public pure {
        IProtocolAdapter.Delta memory zero = DeltaProof.zero();

        // Generate a random point on the curve.
        IProtocolAdapter.Delta memory rhs =
            _mul({p: IProtocolAdapter.Delta({x: DeltaGen.SECP256K1_GX, y: DeltaGen.SECP256K1_GY}), k: k});
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: rhs.x, _y: rhs.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Right-hand side point must be on the curve."
        );

        // Add the two points and check that the sum is a curve point.
        IProtocolAdapter.Delta memory sum = zero.add(rhs);
        assertEq(sum.x, rhs.x, "zero + rhs x should equal rhs x");
        assertEq(sum.y, rhs.y, "zero + rhs y should equal rhs y");
    }

    function testFuzz_add_adding_two_curve_points_produces_a_curve_point(uint32 k1, uint32 k2) public pure {
        // Generate two random points on the curve.
        IProtocolAdapter.Delta memory lhs =
            _mul({p: IProtocolAdapter.Delta({x: DeltaGen.SECP256K1_GX, y: DeltaGen.SECP256K1_GY}), k: k1});
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: lhs.x, _y: lhs.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Left-hand side point must be on the curve."
        );

        IProtocolAdapter.Delta memory rhs =
            _mul({p: IProtocolAdapter.Delta({x: DeltaGen.SECP256K1_GX, y: DeltaGen.SECP256K1_GY}), k: k2});
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: rhs.x, _y: rhs.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Right-hand side must be on the curve."
        );

        // Add the two points and check that the sum is a curve point.
        IProtocolAdapter.Delta memory sum = lhs.add(rhs);
        assertTrue(
            EllipticCurve.isOnCurve({
                _x: sum.x, _y: sum.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "Sum must be on the curve."
        );
    }

    function test_zero_is_not_on_the_curve() public pure {
        IProtocolAdapter.Delta memory p2 = DeltaProof.zero();
        assertFalse(
            EllipticCurve.isOnCurve({
                _x: p2.x, _y: p2.y, _aa: DeltaProof._AA, _bb: DeltaProof._BB, _pp: DeltaProof._PP
            }),
            "zero point should not be on the curve"
        );
    }

    function _getBoundedDeltaInstances(uint256 kind, DeltaFuzzing.InstanceInputsExceptKind[] memory fuzzerInputs)
        internal
        pure
        returns (DeltaGen.InstanceInputs[] memory deltaInputs)
    {
        // Array length
        uint256 boundedLength = bound(fuzzerInputs.length, 0, 10);

        // solhint-disable-next-line no-inline-assembly
        assembly {
            mstore(fuzzerInputs, boundedLength)
        }

        deltaInputs = new DeltaGen.InstanceInputs[](fuzzerInputs.length);
        for (uint256 i = 0; i < fuzzerInputs.length; i++) {
            deltaInputs[i] = DeltaGen.InstanceInputs({
                kind: kind,
                valueCommitmentRandomness: fuzzerInputs[i].valueCommitmentRandomness,
                quantity: fuzzerInputs[i].quantity,
                consumed: fuzzerInputs[i].consumed
            });
        }
    }

    function _mul(IProtocolAdapter.Delta memory p, uint256 k)
        internal
        pure
        returns (IProtocolAdapter.Delta memory product)
    {
        (product.x, product.y) =
            EllipticCurve.ecMul({_k: k, _x: p.x, _y: p.y, _aa: DeltaProof._AA, _pp: DeltaProof._PP});
    }
}
