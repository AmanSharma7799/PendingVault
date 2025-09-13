require("dotenv").config();
const { ethers } = require("ethers");

// Load environment variables
const RPC_URL = process.env.RPC_URL;
const PRIVATE_KEY = process.env.PRIVATE_KEY;
const CONTRACT_ADDRESS = process.env.CONTRACT_ADDRESS;

// ABI snippet (only needed functions and events)
const ABI = [
  "event PendingTxCreated(uint256 indexed txId, address indexed user, address token, address to, uint256 amount, uint256 deadline)",
  "function cancelPendingTx(uint256 txId) external",
  "function pendingTransactions(uint256 txId) external view returns (address user, address token, address to, uint256 amount, bool approved, bool executed, uint256 deadline)",
];

async function main() {
  // Setup provider and wallet
  const provider = new ethers.JsonRpcProvider(RPC_URL);
  const wallet = new ethers.Wallet(PRIVATE_KEY, provider);

  // Connect to contract
  const vault = new ethers.Contract(CONTRACT_ADDRESS, ABI, wallet);

  console.log("Monitoring pending transactions for auto-cancel...");

  // Listen for new pending transactions
  vault.on(
    "PendingTxCreated",
    async (txId, user, token, to, amount, deadline, event) => {
      console.log(`\nNew pending transaction detected:
    Tx ID: ${txId}
    User: ${user}
    Token: ${token}
    To: ${to}
    Amount: ${ethers.formatEther(amount)} ETH
    Deadline: ${new Date(Number(deadline) * 1000).toLocaleString()}`);

      // Start countdown to cancel automatically
      const waitTime = Number(deadline) * 1000 - Date.now();
      if (waitTime <= 0) {
        console.log(
          `Deadline already passed. Cancelling Tx ${txId} immediately.`
        );
        await cancelTx(vault, txId);
      } else {
        console.log(`Will cancel Tx ${txId} in ${waitTime / 1000} seconds.`);
        setTimeout(async () => {
          await cancelTx(vault, txId);
        }, waitTime);
      }
    }
  );
}

// Function to cancel the transaction
async function cancelTx(vault, txId) {
  try {
    console.log(`Attempting to cancel Tx ID ${txId}...`);
    const tx = await vault.cancelPendingTx(txId);
    await tx.wait();
    console.log(`✅ Successfully cancelled Tx ID ${txId}`);
  } catch (error) {
    console.error(`❌ Failed to cancel Tx ID ${txId}:`, error.reason || error);
  }
}

main().catch(console.error);
