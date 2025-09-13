# ⏳ Pending Vault Monorepo

A **dApp system** for managing transactions with an **approval workflow** and **timelock**.  
Any outgoing ETH or ERC20 transfer first enters a **pending state**, requiring explicit approval or denial by the user.  
If the timelock expires without approval, the transaction is **automatically canceled** by an off-chain automation service.

---

## **Features**

- ✅ Supports **ETH** and **ERC20 tokens**
- 🔒 Pending transactions require **manual approval** before execution
- ⏰ Built-in **timelock**: auto-expire if not approved within `X` hours
- 📜 Transparent **on-chain event logs** for pending/approved/denied actions
- ⚙️ **Off-chain backend bot** monitors expired transactions and auto-cancels them
- 🗂️ **Monorepo structure** for smart contracts & backend

---
