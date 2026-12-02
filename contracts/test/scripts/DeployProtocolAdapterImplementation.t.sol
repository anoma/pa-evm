// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {RiscZeroVerifierSelectors} from "anoma-risc0-deployments-2.0.1/src/RiscZeroVerifierSelectors.sol";
import {SupportedNetworks} from "anoma-risc0-deployments-2.0.1/src/SupportedNetworks.sol";

import {DeployProtocolAdapterImplementation} from "../../script/DeployProtocolAdapterImplementation.s.sol";
import {Parameters} from "../../script/libs/Parameters.sol";
import {ProtocolAdapter} from "../../src/ProtocolAdapter.sol";
import {RiscZeroRouterFixture} from "../fixtures/RiscZeroRouterFixture.sol";

/// @notice Checks the implementation deploy script.
contract DeployProtocolAdapterImplementationTest is RiscZeroRouterFixture {
    /// @dev The local development chain, which has no RISC Zero deployment.
    uint256 internal constant _UNSUPPORTED_CHAIN_ID = 31337;

    function test_run_deploys_the_staging_implementation_deterministically() public {
        _deployRiscZeroRouter();

        _expectDeterministicDeployment({isProduction: false});
    }

    function test_run_deploys_the_production_implementation_deterministically() public {
        _deployRiscZeroRouter();

        _expectDeterministicDeployment({isProduction: true});
    }

    function test_run_reverts_if_the_implementation_is_already_deployed() public {
        _deployRiscZeroRouter();

        DeployProtocolAdapterImplementation script = new DeployProtocolAdapterImplementation();
        address implementation = script.run({isProduction: false});

        vm.expectRevert(
            abi.encodeWithSelector(
                DeployProtocolAdapterImplementation.ImplementationAlreadyDeployed.selector, implementation
            )
        );
        script.run({isProduction: false});
    }

    function test_predict_matches_the_address_run_deploys() public {
        _deployRiscZeroRouter();

        DeployProtocolAdapterImplementation script = new DeployProtocolAdapterImplementation();
        (address predicted,) = script.predict({chainId: block.chainid, isProduction: false});

        assertEq(script.run({isProduction: false}), predicted, "prediction differs from the deployed implementation");
    }

    function test_predict_reverts_on_an_unsupported_network() public {
        DeployProtocolAdapterImplementation script = new DeployProtocolAdapterImplementation();

        vm.expectRevert(abi.encodeWithSelector(SupportedNetworks.UnsupportedNetwork.selector, _UNSUPPORTED_CHAIN_ID));
        script.predict({chainId: _UNSUPPORTED_CHAIN_ID, isProduction: false});
    }

    function _expectDeterministicDeployment(bool isProduction) internal {
        DeployProtocolAdapterImplementation script = new DeployProtocolAdapterImplementation();
        ProtocolAdapter implementation = ProtocolAdapter(script.run(isProduction));

        (address allowedCaller1, address allowedCaller2) = Parameters.allowedCallers(isProduction);
        SupportedNetworks.Data memory data = getRouterData();
        address predicted = vm.computeCreate2Address(
            script.IMPLEMENTATION_SALT(),
            keccak256(
                abi.encodePacked(
                    type(ProtocolAdapter).creationCode,
                    abi.encode(
                        data.router,
                        RiscZeroVerifierSelectors._GROTH16_VERIFIER_SELECTOR,
                        allowedCaller1,
                        allowedCaller2
                    )
                )
            )
        );

        assertEq(address(implementation), predicted, "implementation address differs from the prediction");
        assertEq(implementation.ALLOWED_CALLER_1(), allowedCaller1, "first allowed caller is not the environment's");
        assertEq(implementation.ALLOWED_CALLER_2(), allowedCaller2, "second allowed caller is not the environment's");
    }
}
