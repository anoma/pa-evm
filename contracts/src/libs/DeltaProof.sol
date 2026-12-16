// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ECDSA} from "@openzeppelin-contracts-5.7.0/utils/cryptography/ECDSA.sol";
import {EllipticCurve} from "elliptic-curve-solidity-0.2.5/contracts/EllipticCurve.sol";
import {EfficientHashLib} from "solady-0.1.26/src/utils/EfficientHashLib.sol";

import {IProtocolAdapter} from "../interfaces/IProtocolAdapter.sol";

/// @title DeltaProof
/// @author Anoma Foundation, 2025
/// @notice A library containing methods of the delta proving system.
/// @custom:security-contact security@anoma.foundation
library DeltaProof {
    /// @notice The coefficient a of the secp256k1 (K-256) elliptic curve (y² = x³ + ax + b).
    uint256 internal constant _AA = 0;

    /// @notice The coefficient b of the secp256k1 (K-256) elliptic curve (y² = x³ + ax + b).
    uint256 internal constant _BB = 7;

    /// @notice The field prime modulus (2^256 - 2^32 - 977) of the secp256k1 (K-256) elliptic curve (y² = x³ + ax + b).
    uint256 internal constant _PP = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEFFFFFC2F;

    /// @notice Thrown if the recovered delta public key doesn't match the transaction delta.
    error DeltaMismatch(address expected, address actual);

    /// @notice Thrown when a provided point is not on the curve.
    error PointNotOnCurve(IProtocolAdapter.Delta point);

    /// @notice Returns the elliptic curve point representing the zero delta.
    /// @return zeroDelta The zero delta.
    function zero() internal pure returns (IProtocolAdapter.Delta memory zeroDelta) {
        zeroDelta = IProtocolAdapter.Delta({x: 0, y: 0});
    }

    /// @notice Adds two delta points and returns the sum.
    /// @param lhs The left-hand side point that can also be the zero delta.
    /// @param rhs The right-hand side point that must be a curve point.
    /// @return sum The resulting curve point.
    /// @dev Note that only the right-hand side point is checked to allow adding the zero delta from the left. This is
    /// done due to the delta points being added sequentially starting from the zero delta in the
    /// `ProtocolAdapter.execute()` function.
    function add(IProtocolAdapter.Delta memory lhs, IProtocolAdapter.Delta memory rhs)
        internal
        pure
        returns (IProtocolAdapter.Delta memory sum)
    {
        require(EllipticCurve.isOnCurve({_x: rhs.x, _y: rhs.y, _aa: _AA, _bb: _BB, _pp: _PP}), PointNotOnCurve(rhs));

        (sum.x, sum.y) = EllipticCurve.ecAdd({_x1: lhs.x, _y1: lhs.y, _x2: rhs.x, _y2: rhs.y, _aa: _AA, _pp: _PP});
    }

    /// @notice Converts an elliptic curve point to an Ethereum account address.
    /// @param delta The elliptic curve point.
    /// @return account The associated account.
    function toAccount(IProtocolAdapter.Delta memory delta) internal pure returns (address account) {
        // Hash the public key with Keccak-256.
        bytes32 hashedKey = EfficientHashLib.hash(delta.x, delta.y);

        // Take the last 20 bytes to obtain an Ethereum address.
        account = address(uint160(uint256(hashedKey)));
    }

    /// @notice Computes the hash that the delta proof signs: the Keccak-256 hash of one byte string, the action tree
    /// roots as ordered in the transaction, then the x and the y coordinate of the transaction delta. The hash doubles
    /// as the transaction ID.
    /// @param actionTreeRoots The action tree roots as ordered in the transaction.
    /// @param transactionDelta The transaction delta.
    /// @return messageHash The hash that the delta proof signs.
    /// @dev The hash holds the transaction delta, so that it fixes the key that the signature is verified against.
    function computeMessageHash(bytes32[] memory actionTreeRoots, IProtocolAdapter.Delta memory transactionDelta)
        internal
        pure
        returns (bytes32 messageHash)
    {
        messageHash = EfficientHashLib.hash(abi.encodePacked(actionTreeRoots, transactionDelta.x, transactionDelta.y));
    }

    /// @notice Verifies a delta proof.
    /// @param proof The delta proof.
    /// @param transactionDelta The transaction delta.
    /// @param actionTreeRoots The action tree roots as ordered in the transaction.
    /// @return messageHash The hash that the delta proof signs, which doubles as the transaction ID.
    function verify(
        bytes memory proof,
        IProtocolAdapter.Delta memory transactionDelta,
        bytes32[] memory actionTreeRoots
    ) internal pure returns (bytes32 messageHash) {
        messageHash = computeMessageHash(actionTreeRoots, transactionDelta);

        // Verify the delta proof using the ECDSA.recover API to obtain the address
        address recovered = ECDSA.recover({hash: messageHash, signature: proof});

        // Convert the public key to an address
        address expected = toAccount(transactionDelta);

        // Compare it with the recovered address
        require(recovered == expected, DeltaMismatch({expected: expected, actual: recovered}));
    }
}
