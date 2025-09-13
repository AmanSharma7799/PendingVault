// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/PendingTxVault.sol";

contract DeployPendingTxVault is Script {
    function run() external {
        // Timelock in seconds (e.g., 24 hours)
        uint256 timelockDuration = 24 hours;

        // Start broadcasting transactions with your private key
        vm.startBroadcast();

        PendingTxVault vault = new PendingTxVault(timelockDuration);

        console.log("PendingTxVault deployed at:", address(vault));

        vm.stopBroadcast();
    }
}
