// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract PendingTxVault is ReentrancyGuard {
    enum TxStatus {
        Pending,
        Approved,
        Rejected,
        Expired
    }

    struct PendingTx {
        address token; // address(0) for ETH
        address from;
        address to;
        uint256 amount;
        TxStatus status;
        uint256 timestamp;
    }

    mapping(uint256 => PendingTx) public pendingTransactions;
    uint256 public nextTxId;

    /// @notice Maximum time (in seconds) a pending transaction remains valid
    uint256 public immutable TIMELOCK;

    event PendingCreated(
        uint256 indexed txId,
        address indexed from,
        address indexed to,
        address token,
        uint256 amount
    );

    event Approved(uint256 indexed txId);
    event Rejected(uint256 indexed txId);
    event Expired(uint256 indexed txId);

    constructor(uint256 _timelock) {
        require(_timelock > 0, "timelock must be > 0");
        TIMELOCK = _timelock;
    }

    /**
     * @notice Create a pending transaction
     * @param token Token address or address(0) for ETH
     * @param to Recipient address
     * @param amount Amount of ETH or tokens
     */
    function createPendingTx(
        address token,
        address to,
        uint256 amount
    ) external payable nonReentrant returns (uint256) {
        require(to != address(0), "invalid recipient");
        require(amount > 0, "amount must be > 0");

        if (token == address(0)) {
            // ETH transfer
            require(msg.value == amount, "ETH amount mismatch");
        } else {
            // ERC20 transfer
            require(msg.value == 0, "No ETH with ERC20");
            IERC20(token).transferFrom(msg.sender, address(this), amount);
        }

        uint256 txId = nextTxId++;
        pendingTransactions[txId] = PendingTx({
            token: token,
            from: msg.sender,
            to: to,
            amount: amount,
            status: TxStatus.Pending,
            timestamp: block.timestamp
        });

        emit PendingCreated(txId, msg.sender, to, token, amount);
        return txId;
    }

    /**
     * @notice Approve a pending transaction and release the funds
     */
    function approvePendingTx(uint256 txId) external nonReentrant {
        PendingTx storage txn = pendingTransactions[txId];

        require(txn.status == TxStatus.Pending, "not pending");
        require(
            block.timestamp <= txn.timestamp + TIMELOCK,
            "transaction expired"
        );

        txn.status = TxStatus.Approved;

        if (txn.token == address(0)) {
            // Release ETH
            (bool success, ) = txn.to.call{value: txn.amount}("");
            require(success, "ETH transfer failed");
        } else {
            // Release ERC20
            IERC20(txn.token).transfer(txn.to, txn.amount);
        }

        emit Approved(txId);
    }

    /**
     * @notice Reject a pending transaction manually
     */
    function rejectPendingTx(uint256 txId) external {
        PendingTx storage txn = pendingTransactions[txId];
        require(txn.status == TxStatus.Pending, "not pending");

        txn.status = TxStatus.Rejected;
        emit Rejected(txId);
    }

    /**
     * @notice Expire a pending transaction after the timelock has passed
     * @dev This can be called by anyone (user, bot, Chainlink Keeper)
     */
    function expirePendingTx(uint256 txId) external {
        PendingTx storage txn = pendingTransactions[txId];

        require(txn.status == TxStatus.Pending, "not pending");
        require(
            block.timestamp > txn.timestamp + TIMELOCK,
            "timelock not reached"
        );

        txn.status = TxStatus.Expired;
        emit Expired(txId);
    }

    /// @notice Allow contract to receive ETH
    receive() external payable {}
}
