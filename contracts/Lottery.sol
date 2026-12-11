// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title Class Lottery
/// @notice Fixed-price tickets, one random winner, winner claims the pot.
/// @dev No owner and no admin functions: the deployer has the same rights as everyone.
contract Lottery {
    uint256 public constant ticketPrice = 0.001 ether;
    uint256 public immutable endTime;

    address[] public players;
    address public winner;
    uint256 public prize;
    bool public drawn;
    bool public claimed;

    event TicketBought(address indexed buyer, uint256 ticketNumber);
    event WinnerPicked(address indexed winner, uint256 prize);
    event PrizeClaimed(address indexed winner, uint256 prize);

    constructor(uint256 minutesOpen) {
        require(minutesOpen > 0, "Choose a positive duration");
        endTime = block.timestamp + minutesOpen * 1 minutes;
    }

    /// @notice Buy one ticket for exactly 0.001 ETH, only before closing.
    function enter() external payable {
        require(block.timestamp < endTime, "Sales closed");
        require(msg.value == ticketPrice, "Wrong ticket price");
        players.push(msg.sender);
        emit TicketBought(msg.sender, players.length);
    }

    /// @notice After closing, anyone can draw once. The caller cannot choose the winner.
    function drawWinner() external {
        require(block.timestamp >= endTime, "Sales still open");
        require(players.length > 0, "No tickets sold");
        require(!drawn, "Winner already drawn");

        drawn = true;

        uint256 index = uint256(
            keccak256(abi.encodePacked(block.prevrandao, block.timestamp, players.length))
        ) % players.length;

        winner = players[index];
        prize = address(this).balance;

        emit WinnerPicked(winner, prize);
    }

    /// @notice Only the winner can collect the prize, only once.
    function claimPrize() external {
        require(drawn, "Winner not drawn yet");
        require(msg.sender == winner, "Only the winner can claim");
        require(!claimed, "Prize already claimed");

        claimed = true; // effects before interaction
        uint256 amount = prize;

        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "Prize transfer failed"); // revert undoes `claimed`, so retry is possible

        emit PrizeClaimed(msg.sender, amount);
    }

    function playerCount() external view returns (uint256) {
        return players.length;
    }

    function pot() public view returns (uint256) {
        return address(this).balance;
    }
}
