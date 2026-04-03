// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {TodoV1} from "../src/todoV1.sol";

contract TodoV1Test is Test {
    address internal owner = makeAddr("owner");
    address internal yusrah = makeAddr("yusrah");
    address internal jason = makeAddr("jason");

    address internal proxy;
    TodoV1 internal todo;

    function setUp() public {
        proxy = Upgrades.deployUUPSProxy("todoV1.sol:TodoV1", abi.encodeCall(TodoV1.initialize, (owner)));
        todo = TodoV1(proxy);
    }

    function test_initializeOwner() public view {
        assertEq(todo.owner(), owner);
    }

    function test_InitializeOnce() public {
        vm.expectRevert();
        todo.initialize(owner);
    }

    function test_EmptyText() public {
        vm.warp(1_000);
        vm.prank(yusrah);
        vm.expectRevert(bytes("Empty text"));
        todo.createTodo("", block.timestamp + 601);
    }

    function test_DeadlineTooSoon() public {
        vm.warp(1_000);
        vm.prank(yusrah);
        vm.expectRevert(bytes("Deadline must be at least 10 mins away"));
        todo.createTodo("x", block.timestamp + 600);
    }

    function test_Create() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.prank(yusrah);
        uint256 id = todo.createTodo("buy milk", deadline);

        assertEq(id, 1);
        assertEq(todo.getTotalTodoCount(), 1);

        TodoV1.Todo memory t = todo.getTodo(id);
        assertEq(t.id, id);
        assertEq(t.owner, yusrah);
        assertEq(t.text, "buy milk");
        assertEq(uint256(t.status), uint256(TodoV1.Status.Pending));
        assertEq(t.deadline, deadline);
    }

    function test_MyIds() public {
        vm.warp(1_000);
        uint256 d1 = block.timestamp + 601;
        uint256 d2 = block.timestamp + 900;

        vm.startPrank(yusrah);
        uint256 a1 = todo.createTodo("a1", d1);
        uint256 a2 = todo.createTodo("a2", d2);
        vm.stopPrank();

        vm.prank(jason);
        todo.createTodo("b1", d1);

        vm.prank(yusrah);
        uint256[] memory ids = todo.getMyTodoIds();
        assertEq(ids.length, 2);
        assertEq(ids[0], a1);
        assertEq(ids[1], a2);
    }

    function test_CompleteOnlyOwner() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.prank(yusrah);
        uint256 id = todo.createTodo("x", deadline);

        vm.prank(jason);
        vm.expectRevert(bytes("Not the owner"));
        todo.completeTodo(id);
    }

    function test_CompleteDone() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.startPrank(yusrah);
        uint256 id = todo.createTodo("ship", deadline);
        todo.completeTodo(id);
        vm.stopPrank();

        TodoV1.Todo memory t = todo.getTodo(id);
        assertEq(uint256(t.status), uint256(TodoV1.Status.Done));
    }

    function test_CompleteLate() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.startPrank(yusrah);
        uint256 id = todo.createTodo("ship late", deadline);
        vm.warp(deadline + 1);
        todo.completeTodo(id);
        vm.stopPrank();

        TodoV1.Todo memory t = todo.getTodo(id);
        assertEq(uint256(t.status), uint256(TodoV1.Status.Defaulted));
    }

    function test_EditOnlyOwner() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.prank(yusrah);
        uint256 id = todo.createTodo("x", deadline);

        vm.prank(jason);
        vm.expectRevert(bytes("Not the owner"));
        todo.editTodo(id, "y", block.timestamp + 1_200);
    }

    function test_EditAfterComplete() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.startPrank(yusrah);
        uint256 id = todo.createTodo("x", deadline);
        todo.completeTodo(id);
        vm.expectRevert(bytes("Cannot edit completed todos"));
        todo.editTodo(id, "y", block.timestamp + 1_200);
        vm.stopPrank();
    }

    function test_Edit() public {
        vm.warp(1_000);
        uint256 deadline = block.timestamp + 601;

        vm.startPrank(yusrah);
        uint256 id = todo.createTodo("old", deadline);
        uint256 newDeadline = block.timestamp + 1_200;
        todo.editTodo(id, "new", newDeadline);
        vm.stopPrank();

        TodoV1.Todo memory t = todo.getTodo(id);
        assertEq(t.text, "new");
        assertEq(t.deadline, newDeadline);
    }
}
