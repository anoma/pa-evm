// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Vm} from "forge-std-1.17.0/src/Vm.sol";

/// @title CreationCodes
/// @author Anoma Foundation, 2026
/// @notice Reads the creation code of a contract that the scripts deploy from the artifact that
/// `just contracts-build-implementation` writes, and checks it against the hash that `creation-code-hashes.json`
/// records for the source version.
/// @custom:security-contact security@anoma.foundation
library CreationCodes {
    /// @notice The artifact of the protocol adapter implementation.
    string internal constant _PROTOCOL_ADAPTER_ARTIFACT = "out-implementation/ProtocolAdapter.sol/ProtocolAdapter.json";

    /// @notice The artifact of the ERC-1967 proxy.
    string internal constant _ERC1967_PROXY_ARTIFACT = "out-implementation/ERC1967Proxy.sol/ERC1967Proxy.json";

    /// @notice The recorded creation code hashes, which `just contracts-gen-code-hashes` writes.
    string internal constant _HASHES_FILE = "creation-code-hashes.json";

    /// @notice The cheatcode contract that reads the artifacts and the hashes.
    Vm private constant _VM = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    /// @notice Thrown if the creation code of an artifact does not have the recorded hash.
    /// @param artifact The artifact path.
    /// @param recordedHash The hash that `creation-code-hashes.json` records.
    /// @param artifactHash The hash of the creation code in the artifact.
    error CreationCodeNotRecorded(string artifact, bytes32 recordedHash, bytes32 artifactHash);

    /// @notice Returns the checked creation code of the protocol adapter implementation.
    /// @return code The creation code, without constructor arguments.
    function protocolAdapter() internal view returns (bytes memory code) {
        code = read({artifact: _PROTOCOL_ADAPTER_ARTIFACT, key: ".ProtocolAdapter"});
    }

    /// @notice Returns the checked creation code of the ERC-1967 proxy.
    /// @return code The creation code, without constructor arguments.
    function erc1967Proxy() internal view returns (bytes memory code) {
        code = read({artifact: _ERC1967_PROXY_ARTIFACT, key: ".ERC1967Proxy"});
    }

    /// @notice Returns the creation code of an artifact, and reverts unless it has the hash recorded under a key.
    /// @param artifact The artifact path, relative to the project root.
    /// @param key The JSON key of the recorded hash.
    /// @return code The creation code, without constructor arguments.
    function read(string memory artifact, string memory key) internal view returns (bytes memory code) {
        code = _VM.getCode(artifact);
        bytes32 artifactHash = keccak256(code);
        // forge-lint: disable-next-line(unsafe-cheatcode) `fs_permissions` allows only reads, and only of the artifacts and the records.
        bytes32 recordedHash = _VM.parseJsonBytes32(_VM.readFile(_HASHES_FILE), key);
        require(
            artifactHash == recordedHash,
            CreationCodeNotRecorded({artifact: artifact, recordedHash: recordedHash, artifactHash: artifactHash})
        );
    }
}
