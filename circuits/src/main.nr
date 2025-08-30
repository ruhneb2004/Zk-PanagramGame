use dep::keccak256;
fn main(guessHash: Field, answerHash: pub Field, address: pub Field) {
    let guessHashArray: [u8; 32] = guessHash.to_be_bytes();
    let hashedGuessHashArray = keccak256::keccak256(guessHashArray, 32);
    let hashedGuessHash = Field::from_be_bytes(hashedGuessHashArray);
    assert(hashedGuessHash == answerHash, "Wrong answer");
}

// #[test]
// fn test_main() {
//     main(1, 2);

//     // Uncomment to make test fail
//     // main(1, 1);
// }
