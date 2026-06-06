import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

const TransparaFundModule = buildModule("TransparaFundModule", (m) => {
  // Ambil alamat akun pertama yang terkonfigurasi di Hardhat / MetaMask (.env)
  const deployer = m.getAccount(0);

  // Kirim alamat deployer ke dalam constructor contract sebagai Admin platform
  const transparaFund = m.contract("TransparaFund", [deployer]);

  return { transparaFund };
});

export default TransparaFundModule;
