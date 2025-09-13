// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/PendingTxVault.sol";
import "./mocks/MockERC20.sol";

contract PendingTxVaultTest is Test {
    PendingTxVault vault;
    MockERC20 token;

    address user1 = address(0x111);
    address recipient = address(0x222);

    function setUp() public {
        vault = new PendingTxVault(1 hours); // timelock = 1 hour
        token = new MockERC20();

        // Give user1 tokens and ETH
        vm.deal(user1, 10 ether);
        token.transfer(user1, 1_000 ether);

        // Approve vault to spend tokens
        vm.startPrank(user1);
        token.approve(address(vault), type(uint256).max);
        vm.stopPrank();
    }

    /* ------------------------------------
       Test: ERC20 Pending and Expire
    ------------------------------------ */
    function testERC20TxExpiresAutomatically() public {
        vm.startPrank(user1);

        uint256 txId = vault.createPendingTx(
            address(token),
            recipient,
            100 ether
        );

        // Fast forward beyond timelock
        vm.warp(block.timestamp + 2 hours);

        // Attempting to approve now should fail
        vm.expectRevert("transaction expired");
        vault.approvePendingTx(txId);

        // Mark as expired explicitly
        vault.expirePendingTx(txId);

        // Verify status
        (, , , , PendingTxVault.TxStatus status, ) = vault.pendingTransactions(
            txId
        );
        assertEq(uint256(status), uint256(PendingTxVault.TxStatus.Expired));

        vm.stopPrank();
    }

    /* ------------------------------------
       Test: ETH Pending and Expire
    ------------------------------------ */
    function testETHPendingAndExpire() public {
        vm.startPrank(user1);

        uint256 txId = vault.createPendingTx{value: 1 ether}(
            address(0),
            recipient,
            1 ether
        );

        // Fast forward 3 hours
        vm.warp(block.timestamp + 3 hours);

        // Try approving expired tx -> should revert
        vm.expectRevert("transaction expired");
        vault.approvePendingTx(txId);

        // Expire the tx explicitly
        vault.expirePendingTx(txId);

        // Verify status is expired
        (, , , , PendingTxVault.TxStatus status, ) = vault.pendingTransactions(
            txId
        );
        assertEq(uint256(status), uint256(PendingTxVault.TxStatus.Expired));

        vm.stopPrank();
    }
}
