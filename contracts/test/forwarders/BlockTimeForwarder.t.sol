// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Time} from "@openzeppelin-contracts-5.7.0/utils/types/Time.sol";
import {Test} from "forge-std-1.17.0/src/Test.sol";

import {BlockTimeForwarder} from "../../src/examples/BlockTimeForwarder.sol";

contract BlockTimeForwarderTest is Test {
    BlockTimeForwarder internal _fwd;

    function setUp() public virtual {
        _fwd = new BlockTimeForwarder();
    }

    function test_forwardCall_returns_LT_if_timestamp_is_in_the_past() public view {
        // solhint-disable-next-line not-rely-on-time
        bytes memory passedTimestampBytes = abi.encode(uint48(Time.timestamp() - 1));
        bytes memory output = _fwd.forwardCall("", passedTimestampBytes);

        BlockTimeForwarder.TimeComparison decodedOutput = abi.decode(output, (BlockTimeForwarder.TimeComparison));

        assertEq(uint8(decodedOutput), uint8(BlockTimeForwarder.TimeComparison.LT), "past timestamp should return LT");
    }

    function test_forwardCall_returns_GT_if_timestamp_is_in_the_future() public view {
        bytes memory futureTimestampBytes = abi.encode(type(uint48).max);
        bytes memory output = _fwd.forwardCall("", futureTimestampBytes);

        BlockTimeForwarder.TimeComparison decodedOutput = abi.decode(output, (BlockTimeForwarder.TimeComparison));

        assertEq(uint8(decodedOutput), uint8(BlockTimeForwarder.TimeComparison.GT), "future timestamp should return GT");
    }

    function test_forwardCall_returns_EQ_if_timestamp_is_in_the_present() public view {
        // solhint-disable-next-line not-rely-on-time
        bytes memory presentTimestampBytes = abi.encode(uint48(Time.timestamp()));
        bytes memory output = _fwd.forwardCall("", presentTimestampBytes);

        BlockTimeForwarder.TimeComparison decodedOutput = abi.decode(output, (BlockTimeForwarder.TimeComparison));

        assertEq(
            uint8(decodedOutput), uint8(BlockTimeForwarder.TimeComparison.EQ), "present timestamp should return EQ"
        );
    }

    function testFuzz_forwardCall_accepts_arbitrary_logic(bytes32 logicRef) public view {
        _fwd.forwardCall(logicRef, abi.encode(1));
    }
}
