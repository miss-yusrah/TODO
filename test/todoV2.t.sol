// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {TodoV1} from "../src/todoV1.sol";
import {TodoV2} from "../src/todoV2.sol";

contract TodoV2Test is Test {
    address internal owner = makeAddr("owner");
    address internal yusrah = makeAddr("yusrah");
    address internal jason = makeAddr("jason");

    address internal proxy;
    TodoV1 internal v1;
    TodoV2 internal v2;

    function setUp() public {
        proxy = Upgrades.deployUUPSProxy("todoV1.sol:TodoV1", abi.encodeCall(TodoV1.initialize, (owner)));
        v1 = TodoV1(proxy);
    }

    function _upgrade() internal {
        Upgrades.upgradeProxy(proxy, "todoV2.sol:TodoV2", "", owner);
        v2 = TodoV2(proxy);
    }

    function test_upgradeKeepsData() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.prank(yusrah);
        uint256 id = v1.createTodo("from v1", deadline);

        _upgrade();

        TodoV1.Todo memory t = v2.getTodo(id);
        assertEq(t.id, id);
        assertEq(t.owner, yusrah);
        assertEq(t.text, "from v1");
        assertEq(uint256(t.status), uint256(TodoV1.Status.Pending));
        assertEq(v2.getTotalTodoCount(), 1);
        assertEq(v2.version(), "V2");
    }

    function test_initialiseV2Once() public {
        _upgrade();

        vm.prank(owner);
        v2.initializeV2();

        vm.prank(owner);
        vm.expectRevert();
        v2.initializeV2();
    }

    function test_completeV2CountsDone() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.prank(yusrah);
        uint256 id = v1.createTodo("v2 done", deadline);

        _upgrade();
        vm.prank(owner);
        v2.initializeV2();

        vm.prank(yusrah);
        v2.completeTodoV2(id);

        TodoV1.Todo memory t = v2.getTodo(id);
        assertEq(uint256(t.status), uint256(TodoV1.Status.Done));
        assertEq(v2.getCompletedCount(yusrah), 1);
    }

    function test_resetTodo() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.prank(yusrah);
        uint256 id = v1.createTodo("reset me", deadline);

        _upgrade();
        vm.prank(owner);
        v2.initializeV2();

        vm.startPrank(yusrah);
        v2.completeTodoV2(id);
        v2.resetTodo(id);
        vm.stopPrank();

        TodoV1.Todo memory t = v2.getTodo(id);
        assertEq(uint256(t.status), uint256(TodoV1.Status.Pending));
        assertEq(v2.getCompletedCount(yusrah), 0);
    }

    function test_resetOnlyOwner() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.prank(yusrah);
        uint256 id = v1.createTodo("x", deadline);

        _upgrade();
        vm.prank(owner);
        v2.initializeV2();

        vm.prank(jason);
        vm.expectRevert(bytes("Not the owner"));
        v2.resetTodo(id);
    }
}
