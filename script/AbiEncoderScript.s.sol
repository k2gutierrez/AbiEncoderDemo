// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "../lib/forge-std/src/Script.sol";
import {AbiEncoder} from "../src/AbiEncoder.sol";

contract AbiEncoderScript is Script {
    AbiEncoder public abiEncoder;

    // function setUp() public {}

    function run() public returns(AbiEncoder) {
        vm.startBroadcast();

        abiEncoder = new AbiEncoder();

        vm.stopBroadcast();
        return abiEncoder;
    }
}
