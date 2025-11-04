const hre = require("hardhat");

async function main() {
  const [deployer] = await hre.ethers.getSigners();

  console.log("Deploying Loyalty Program contract with account:", deployer.address);

  const LoyaltyProgram = await hre.ethers.getContractFactory("LoyaltyProgram");
  const loyaltyProgram = await LoyaltyProgram.deploy();

  await loyaltyProgram.deployed();

  console.log("Loyalty Program deployed to:", loyaltyProgram.address);
}

main()
  .then(() => process.exit(0))
  .catch(error => {
    console.error(error);
    process.exit(1);
  });
