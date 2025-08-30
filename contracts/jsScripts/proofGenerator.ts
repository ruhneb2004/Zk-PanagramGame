import { Noir } from "@noir-lang/noir_js";
import { UltraHonkBackend } from "@aztec/bb.js";
import { fileURLToPath } from "url";
import path from "path";
import { readFileSync } from "fs";
import { AbiCoder } from "ethers/lib/utils";

// try {
//   const proof = await generateProof();
//   if (proof !== undefined) {
//     process.stdout.write(proof);
//     process.exit(0);
//   }
// } catch (e) {
//   process.exit(1);
// }

const __filename = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../../circuits/target/zkPanagram.json"
);
const file = readFileSync(__filename, "utf-8");
const circuit = JSON.parse(file);

async function generateProof() {
  const inputArray = process.argv.slice(2);
  try {
    const input = {
      guessHash: inputArray[0],
      answerHash: inputArray[1],
      address: inputArray[2],
    };
    const noir = new Noir(circuit);
    const { witness } = await noir.execute(input);
    const originalLog = console.log;
    console.log = () => {};
    const bb = new UltraHonkBackend(circuit.bytecode, { threads: 1 });
    console.log = originalLog;
    const { proof } = await bb.generateProof(witness, { keccak: true });
    const encodedProof = new AbiCoder().encode(["bytes"], [proof]);
    return encodedProof;
  } catch (error) {
    console.error("Error generating proof:", error);
  }
}

(async () => {
  const proof = await generateProof();
  if (proof !== undefined) {
    process.stdout.write(proof);
    process.exit(0);
  } else {
    process.exit(1);
  }
})();
