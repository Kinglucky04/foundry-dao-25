// SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract Box is Ownable {
    uint256 private sNumber;

    event NumberChanged(uint256 number);

    constructor() Ownable(msg.sender) {}

    function storeNumber(uint256 newNumber) public onlyOwner {
        sNumber = newNumber;

        emit NumberChanged(newNumber);
    }

    function getNumber() external view returns (uint256) {
        return sNumber;
    }
}
