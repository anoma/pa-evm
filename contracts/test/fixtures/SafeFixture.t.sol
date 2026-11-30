// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {IOwnerManager} from "safe-smart-account-1.5.0/contracts/interfaces/IOwnerManager.sol";

import {SafeFixture} from "./SafeFixture.sol";

/// @notice Checks the Safe deployment helper of the fixture.
contract SafeFixtureTest is SafeFixture {
    function test_deploySafeAt_installs_a_safe_at_the_target() public {
        address owner = makeAddr("safe owner");
        address target = makeAddr("target");

        assertEq(_deploySafeAt({target: target, owner: owner}), target, "the Safe is not at the target");

        address[] memory owners = IOwnerManager(target).getOwners();
        assertEq(owners.length, 1, "the Safe does not have exactly one owner");
        assertEq(owners[0], owner, "the Safe owner differs");
        assertEq(IOwnerManager(target).getThreshold(), 1, "the Safe threshold is not one");
    }
}
