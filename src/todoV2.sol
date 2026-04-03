// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {TodoV1} from "./todoV1.sol";

/// @custom:oz-upgrades-from src/todoV1.sol:TodoV1
contract TodoV2 is TodoV1 {
    // New storage must be appended in upgrades.
    mapping(address => uint256) private completedByUser;

    event TodoReset(uint256 indexed id);

    function initializeV2() public reinitializer(2) onlyOwner {
        // Reserved for V2 initialization.
    }

    function completeTodoV2(uint256 _id) external exists(_id) onlyTodoOwner(_id) {
        Todo storage todo = todos[_id];
        require(todo.status == Status.Pending, "Todo is already finalized");

        if (block.timestamp > todo.deadline) {
            todo.status = Status.Defaulted;
        } else {
            todo.status = Status.Done;
            completedByUser[msg.sender] += 1;
        }

        emit StatusUpdated(_id, todo.status);
    }

    function resetTodo(uint256 _id) external exists(_id) onlyTodoOwner(_id) {
        Todo storage todo = todos[_id];
        require(todo.status != Status.Pending, "Todo is already pending");

        if (todo.status == Status.Done && completedByUser[msg.sender] > 0) {
            completedByUser[msg.sender] -= 1;
        }

        todo.status = Status.Pending;
        emit TodoReset(_id);
        emit StatusUpdated(_id, Status.Pending);
    }

    function getCompletedCount(address user) external view returns (uint256) {
        return completedByUser[user];
    }

    function version() external pure returns (string memory) {
        return "V2";
    }
}
