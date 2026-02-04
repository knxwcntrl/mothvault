const { ethers } = require("hardhat");

async function main() {
  console.log("🦋 Deploying MothVault...\n");

  const [deployer] = await ethers.getSigners();
  console.log("Deploying with account:", deployer.address);
  console.log("Account balance:", (await ethers.provider.getBalance(deployer.address)).toString());

  // Base Sepolia USDC address (testnet)
  // Note: You'll need to use the correct testnet USDC address
  const USDC_ADDRESS = process.env.USDC_ADDRESS || "0x036CbD53842c5426634e7929541eC2318f3dCF7e"; // Base Sepolia USDC
  
  // Initial agents (deployer + any additional)
  const initialAgents = [deployer.address];
  if (process.env.ADDITIONAL_AGENTS) {
    initialAgents.push(...process.env.ADDITIONAL_AGENTS.split(","));
  }
  
  // Configuration
  const requiredSignatures = 1; // Start with 1 for testing
  const dailyLimit = ethers.parseUnits("1000", 6); // 1000 USDC daily limit

  console.log("\n📋 Configuration:");
  console.log("  USDC Address:", USDC_ADDRESS);
  console.log("  Initial Agents:", initialAgents);
  console.log("  Required Signatures:", requiredSignatures);
  console.log("  Daily Limit:", ethers.formatUnits(dailyLimit, 6), "USDC");

  // Deploy MothVault
  const MothVault = await ethers.getContractFactory("MothVault");
  const vault = await MothVault.deploy(
    USDC_ADDRESS,
    initialAgents,
    requiredSignatures,
    dailyLimit
  );

  await vault.waitForDeployment();
  const vaultAddress = await vault.getAddress();

  console.log("\n✅ MothVault deployed!");
  console.log("  Contract Address:", vaultAddress);
  console.log("  Explorer:", `https://sepolia.basescan.org/address/${vaultAddress}`);

  // Verify contract info
  console.log("\n📊 Vault Info:");
  console.log("  Agents:", await vault.getAgents());
  console.log("  Required Signatures:", (await vault.requiredSignatures()).toString());
  console.log("  Daily Limit:", ethers.formatUnits(await vault.dailyLimit(), 6), "USDC");
  console.log("  Balance:", ethers.formatUnits(await vault.getBalance(), 6), "USDC");

  console.log("\n🦋 Moths are ready to manage the treasury!");
  
  return vaultAddress;
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
