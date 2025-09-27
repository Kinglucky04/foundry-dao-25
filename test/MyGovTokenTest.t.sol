// SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {GovToken} from "../src/GovToken.sol";
import {Box} from "../src/Box.sol";
import {MyGovernor} from "../src/myGovernor.sol";
import {TimeLock} from "../src/TimeLock.sol";

contract MyGovernorTest is Test {
    GovToken govToken;
    Box box;
    MyGovernor myGovernor;
    TimeLock timeLock;

    address public USER = makeAddr("user");
    address[] proposers;
    address[] executors;
    uint256[] values;
    bytes[] calldatas;
    address[] targets;

    uint256 public constant INITIAL_SUPPLY = 100 ether;
    uint256 public constant MIN_DELAY = 3600;
    uint256 public constant VOTING_DELAY = 1;
    uint256 public constant VOTING_PERIOD = 50400;

    function setUp() external {
        govToken = new GovToken(USER);
        vm.startPrank(USER);
        govToken.mint(USER, INITIAL_SUPPLY);
        govToken.delegate(USER);
        timeLock = new TimeLock(MIN_DELAY, proposers, executors);
        myGovernor = new MyGovernor(govToken, timeLock);

        bytes32 proposerRole = timeLock.PROPOSER_ROLE();
        bytes32 executorRole = timeLock.EXECUTOR_ROLE();
        bytes32 adminRole = timeLock.DEFAULT_ADMIN_ROLE();

        timeLock.grantRole(proposerRole, address(myGovernor));
        timeLock.grantRole(executorRole, address(0));
        timeLock.revokeRole(adminRole, USER);
        vm.stopPrank();

        box = new Box();
        box.transferOwnership(address(timeLock));
    }

    function testCantUpdateBoxWithOutGovernance() public {
        vm.prank(USER);
        vm.expectRevert();
        box.storeNumber(1);
    }

    function testCanUpdateWithGovernance() public {
        uint256 valueToStore = 444;
        string memory description = "store 8 in box";
        bytes memory encodedfunctionCall = abi.encodeWithSignature("storeNumber(uint256)", valueToStore);
        values.push(0);
        calldatas.push(encodedfunctionCall);
        targets.push(address(box));

        uint256 proposalId = myGovernor.propose(targets, values, calldatas, description);

        console.log("Proposal state: ", uint256(myGovernor.state(proposalId)));

        // Move to voting start
        uint256 snapshot = myGovernor.proposalSnapshot(proposalId);
        vm.roll(snapshot + 1);

        vm.prank(USER);
        myGovernor.castVoteWithReason(proposalId, 1, "Voting is cool");

        // Move past voting period
        uint256 deadline = myGovernor.proposalDeadline(proposalId);
        vm.roll(deadline + 1);

        // qeue

        bytes32 descriptionHash = keccak256(abi.encodePacked(description));
        myGovernor.queue(targets, values, calldatas, descriptionHash);

        vm.warp(block.timestamp + MIN_DELAY + 1);
        vm.roll(block.number + MIN_DELAY + 1);

        //execute
        myGovernor.execute(targets, values, calldatas, descriptionHash);

        assert(box.getNumber() == valueToStore);
        console.log("box value: ", box.getNumber());
    }
}
