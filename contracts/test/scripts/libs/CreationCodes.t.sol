// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test} from "forge-std-1.17.0/src/Test.sol";

import {CreationCodes} from "../../../script/libs/CreationCodes.sol";

/// @notice Checks that the scripts get only the creation code that has the recorded hash.
contract CreationCodesTest is Test {
    /// @notice The proxy artifact, read against the hash of the protocol adapter, is an artifact with other code.
    function test_read_reverts_if_the_artifact_code_does_not_have_the_recorded_hash() public {
        bytes32 artifactHash = keccak256(vm.getCode(CreationCodes._ERC1967_PROXY_ARTIFACT));
        bytes32 recordedHash = vm.parseJsonBytes32(vm.readFile(CreationCodes._HASHES_FILE), ".ProtocolAdapter");
        assertNotEq(artifactHash, recordedHash, "the proxy has the recorded protocol adapter code");

        vm.expectRevert(
            abi.encodeWithSelector(
                CreationCodes.CreationCodeNotRecorded.selector,
                CreationCodes._ERC1967_PROXY_ARTIFACT,
                recordedHash,
                artifactHash
            )
        );
        CreationCodes.read({artifact: CreationCodes._ERC1967_PROXY_ARTIFACT, key: ".ProtocolAdapter"});
    }
}
