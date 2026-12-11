# Decentralized Lottery on Sepolia

## My lottery
- Ticket price: exactly 0.001 test ETH. Sales close at a fixed time set in the constructor (deployment time + minutes open).
- A wallet can buy multiple tickets (each ticket is one entry).
- Anyone can call `drawWinner()` after closing. Only the winning wallet can call `claimPrize()`, and only once. The deployer has no special rights (no owner, no withdraw function).
- Design choice: the prize is not sent during the draw. `drawWinner()` only records the winner and prize, and the winner collects it with `claimPrize()`. A winner that cannot receive ETH therefore cannot block the draw or lock the funds. In `claimPrize()` I set `claimed = true` before sending (checks-effects-interactions) and require the transfer to succeed, so a failed payment reverts and can be retried.

## How to run it
- Verified contract: https://sepolia.etherscan.io/address/0x97473f5eb75FaC8f7c73065d829dEaE76019DA5b#code
- Compiler: 0.8.34, optimizer: disabled, EVM version: Remix default, constructor argument: 10 (minutes open)
- To play a fresh round:
  1. Deploy `Lottery` with the minutes open.
  2. On Etherscan: Write Contract, connect MetaMask, call `enter` with 0.001 ETH.
  3. After closing, call `drawWinner` with 0 ETH.
  4. The winning wallet calls `claimPrize` with 0 ETH.

## My completed round
- Ticket purchase: https://sepolia.etherscan.io/tx/0xa744e8310417a50b28a24c4decb790c2dafd86fb6a1e59f381f48378796466df
- Draw: https://sepolia.etherscan.io/tx/0x76ccaf1bc7844354a1436fc76876a800ff66dc01ae15d71a977d38134e5bc38e
- Prize claim: https://sepolia.etherscan.io/tx/0xfeaf3cef67f1ab30fa75d1171fff3e5a1f824e807864c7dac9f122c247f40f0c
- Tickets sold: 1
- Winner: 0xce1a7A6acdeEAE4C434B1D301B5AE6175C3100A1
- Payout: 0.001 ETH (1,000,000,000,000,000 wei)
- The `PrizeClaimed` payout event is in the Logs tab of the claim receipt.

## What I tested
| Action | Expected | Observed |
|---|---|---|
| Draw before closing (Remix VM) | Refused | Reverted with "Sales still open" |
| Enter with 0.001 ETH from two accounts (Remix VM) | Tickets recorded, pot 0.002 ETH | Succeeded, `TicketBought` event emitted |
| Draw after closing (Remix VM) | Winner recorded | Succeeded, `WinnerPicked` event: prize 0.002 ETH |
| Claim from the winner (Remix VM) | Prize paid | Succeeded, `pot` became 0 |
| Draw with no tickets (Remix VM) | Refused | Refused with "No tickets sold" |
| Full round on Sepolia | Enter, draw, claim all succeed | All three succeeded, `claimed` = true, `pot` = 0 |
| Draw a second time (Sepolia) | Refused | Reverted with "Winner already drawn" |

## What I learned
The draw hashes `block.prevrandao`, `block.timestamp` and the ticket count, then takes the result modulo the number of tickets. All of these are public, so someone who can choose when the draw happens (for example a player using a helper contract, or the block builder) can influence which ticket wins. Before using real money I would use a verifiable randomness service such as Chainlink VRF (or a commit-reveal scheme), and plan for what happens if the service does not respond.
