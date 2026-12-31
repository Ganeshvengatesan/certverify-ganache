// Compiles CertificateRegistry.sol and deploys it to the local Ganache node from account #0.
const fs = require('fs');
const solc = require('solc');
const [, , solPath, expected] = process.argv;
const input = {
  language: 'Solidity',
  sources: { 'CertificateRegistry.sol': { content: fs.readFileSync(solPath, 'utf8') } },
  settings: { evmVersion: 'paris', optimizer: { enabled: true, runs: 200 },
              outputSelection: { '*': { '*': ['evm.bytecode.object'] } } },
};
const out = JSON.parse(solc.compile(JSON.stringify(input)));
const errs = (out.errors || []).filter(e => e.severity === 'error');
if (errs.length) { console.error(errs.map(e => e.formattedMessage).join('\n')); process.exit(1); }
const bytecode = '0x' + out.contracts['CertificateRegistry.sol'].CertificateRegistry.evm.bytecode.object;

const rpcUrl = process.env.RPC_URL || 'http://127.0.0.1:8545';
const rpc = async (method, params = []) => {
  const r = await fetch(rpcUrl, { method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, params }) });
  const j = await r.json(); if (j.error) throw new Error(j.error.message); return j.result;
};
(async () => {
  const [from] = await rpc('eth_accounts');
  console.log('deployer', from, 'nonce', parseInt(await rpc('eth_getTransactionCount', [from, 'latest']), 16));
  const tx = await rpc('eth_sendTransaction', [{ from, data: bytecode, gas: '0x2DC6C0' }]);
  let receipt = null;
  while (!receipt) { receipt = await rpc('eth_getTransactionReceipt', [tx]); if (!receipt) await new Promise(r => setTimeout(r, 300)); }
  console.log('deployed at', receipt.contractAddress, 'status', receipt.status);
  console.log(receipt.contractAddress.toLowerCase() === expected.toLowerCase() ? 'MATCHES appsettings' : 'DIFFERENT from appsettings: ' + expected);
})().catch(e => { console.error(e.message); process.exit(1); });
