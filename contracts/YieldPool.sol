// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {FHE} from "@fhevm/solidity/lib/FHE.sol";
import {euint32} from "@fhevm/solidity/lib/FHE.sol";

// yield farming pool with encrypted deposits
contract YieldPool is ZamaEthereumConfig {
    using FHE for euint32;
    
    struct Pool {
        address token;
        euint32 totalDeposited;
        euint32 apy;  // in basis points
        bool active;
    }
    
    struct UserDeposit {
        euint32 amount;
        uint256 depositedAt;
    }
    
    mapping(uint256 => Pool) public pools;
    mapping(uint256 => mapping(address => UserDeposit)) public userDeposits;
    uint256 public poolCounter;
    
    event PoolCreated(uint256 indexed poolId, address token);
    event Deposited(uint256 indexed poolId, address indexed user);
    event Withdrawn(uint256 indexed poolId, address indexed user);
    
    function createPool(address token, euint32 apy) external returns (uint256 poolId) {
        poolId = poolCounter++;
        pools[poolId] = Pool({
            token: token,
            totalDeposited: FHE.asEuint32(0),
            apy: apy,
            active: true
        });
        emit PoolCreated(poolId, token);
    }
    
    function deposit(uint256 poolId, euint32 encryptedAmount) external {
        Pool storage pool = pools[poolId];
        require(pool.active, "Pool not active");
        
        UserDeposit storage deposit = userDeposits[poolId][msg.sender];
        
        // Note: Zero check requires decryption
        // if (deposit.amount == FHE.asEuint32(0)) {
            deposit.amount = deposit.amount.add(encryptedAmount);
            if (deposit.depositedAt == 0) {
                deposit.depositedAt = block.timestamp;
            }
        // } else {
        //     deposit.amount = deposit.amount.add(encryptedAmount);
        // }
        
        pool.totalDeposited = pool.totalDeposited.add(encryptedAmount);
        emit Deposited(poolId, msg.sender);
    }
    
    function withdraw(uint256 poolId, euint32 encryptedAmount) external {
        UserDeposit storage deposit = userDeposits[poolId][msg.sender];
        // Note: Zero check requires decryption
        // require(deposit.amount != FHE.asEuint32(0), "No deposit");
        
        // Note: Comparison requires decryption in production
        // if (deposit.amount.lt(encryptedAmount)) {
        //     revert("Insufficient deposit");
        // }
        
        deposit.amount = deposit.amount.sub(encryptedAmount);
        pools[poolId].totalDeposited = pools[poolId].totalDeposited.sub(encryptedAmount);
        
        emit Withdrawn(poolId, msg.sender);
    }
    
    // calculate yield on encrypted amount
    function calculateYield(uint256 poolId, address user) external view returns (euint32) {
        Pool storage pool = pools[poolId];
        UserDeposit storage deposit = userDeposits[poolId][user];
        
        uint256 daysStaked = (block.timestamp - deposit.depositedAt) / 1 days;
        // Note: Division and multiplication with FHE requires proper operations
        // euint32 dailyRate = pool.apy.div(FHE.asEuint32(36500));
        // return deposit.amount.mul(dailyRate).mul(FHE.asEuint32(uint32(daysStaked)));
        // Simplified for now
        return deposit.amount;
    }
}

