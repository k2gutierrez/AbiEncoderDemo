// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "../lib/forge-std/src/Test.sol";
import {AbiEncoder} from "../src/AbiEncoder.sol";
import {AbiEncoderScript} from "../script/AbiEncoderScript.s.sol";

contract AbiEncoderTest is Test {
    AbiEncoder public abiEncoder;

    function setUp() public {
        AbiEncoderScript deplyer = new AbiEncoderScript();
        abiEncoder = deplyer.run();
    }

    // Invariant test
    /**
     * @dev Pool id must be invariant to token ordering (tokens are sort internally)
     */
    function testCreatePoolIdentifierSameForBothTokenOrders() external view {
        address tokenA = address(0x1000);
        address tokenB = address(0x2000);
        uint24 fee = 3000;
        bytes32 idAB = abiEncoder.createPoolIdentifier(tokenA, tokenB, fee);
        bytes32 idBA = abiEncoder.createPoolIdentifier(tokenB, tokenA, fee);

        assertEq(idAB, idBA, "Tokens are not correctly sorted");
    }

    function testCreatePoolIdentifierDifferentFeeDifferentId() external view {
        address tokenA = address(0x1000);
        address tokenB = address(0x2000);
        uint24 fee0 = 3000;
        uint24 fee1 = 500;
        bytes32 idLow = abiEncoder.createPoolIdentifier(tokenA, tokenB, fee0);
        bytes32 idHigh = abiEncoder.createPoolIdentifier(tokenB, tokenA, fee1);

        assertTrue(idLow != idHigh, "Different fees must yield different ids");
    }

    function testEncodeTradingPositionReturnsExpectedDataAndHash(
        address user,
        address tokenIn,
        address tokenOut
    ) external  {
        uint256 amountIn = 1 ether;
        uint256 minAmountOut = 2 ether;

        uint256 fixedTs = 1_700_000_000;
        vm.warp(fixedTs);

        (bytes32 positionId, bytes memory encoderData) = abiEncoder.encodeTradingPosition(user, tokenIn, tokenOut, amountIn, minAmountOut, fixedTs);

        bytes memory expected = abi.encodePacked(user, tokenIn, tokenOut, amountIn, minAmountOut, fixedTs);

        assertEq(encoderData, expected, "Encoded trading position mismatch");
        assertEq(positionId, keccak256(expected), "Position id must be keccak of encodedData");
    }

    function testEncodeSwapDataEncodesPathAmountsDeadline() external {
        address[] memory path = new address[](3);
        path[0] = makeAddr("t1");
        path[1] = makeAddr("t2");
        path[2] = makeAddr("t3");

        uint256[] memory amounts = new uint256[](3);
        amounts[0] = 1 ether;
        amounts[1] = 2 ether;
        amounts[2] = 3 ether;

        uint256 deadline = 1e9;

        bytes memory actual = abiEncoder.encodeSwapData(path, amounts, deadline);

        // Build expected packed bytes exactly as the contract does
        bytes memory pathData;
        for (uint256 i; i < path.length; i++) {
            pathData = abi.encodePacked(pathData, path[i]);
        }

        bytes memory amountsData;
        for (uint256 j; j < amounts.length; j++) {
            amountsData = abi.encodePacked(amountsData, amounts[j]);
        }

        bytes memory expected = abi.encodePacked(pathData, amountsData, deadline);
        assertEq(actual, expected, "swap data encoding mismatch");
    }

    function testEncodeSwapDataRevertsOnLengthMismatch() external {
        address[] memory path = new address[](3);
        path[0] = address(0x1);
        path[1] = address(0x2);
        path[2] = address(0x3);

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 10;
        amounts[1] = 20;

        uint256 deadline = 999;

        vm.expectRevert(abi.encodeWithSignature("Error(string)", "Array length mismatch"));
        abiEncoder.encodeSwapData(path, amounts, deadline);

    }

    function testEncodeLimitOrderEncodesAndHashCorrectly() external {
        
        address maker = makeAddr("maker");
        address taker = makeAddr("taker");
        address tokenIn = makeAddr("tokenIn");
        address tokenOut = makeAddr("tokenOut");
        uint256 amountIn = 1e17;
        uint256 amountOut = 1 ether;
        uint256 nonce = 1;
        string memory identifier = "LIMIT_ORDER_V1";
        
        bytes memory expectedOrderData = abi.encodePacked(maker, taker, tokenIn, tokenOut, amountIn, amountOut, nonce, identifier);
        bytes32 expectedHash = keccak256(expectedOrderData);

        (bytes32 orderHash, bytes memory orderData) = abiEncoder.encodeLimitOrder(maker, taker, tokenIn, tokenOut, amountIn, amountOut, nonce);
    
        assertEq(expectedOrderData, orderData, "Encoded Limit Order data mismatch");
        assertEq(expectedHash, orderHash, "Encoded Limit Order Hash mismatch");

    }

    function testEncodeYieldPositionEncodesWithCorrectHash(address user, bytes32 poolId, uint256 amount, uint256 startTime) external view {
        string memory identifier = "YIELD_POSITION";

        bytes32 expectedHash = keccak256(abi.encodePacked(user, poolId, amount, startTime, identifier));

        bytes32 hash = abiEncoder.encodeYieldPosition(user, poolId, amount, startTime);

        assertEq(hash, expectedHash, "Encode Yield Postioon Hash mismatch");

    }

    function testEncodeFlashLoanDataEncodesDataCorrectly(address token, uint256 amount, bytes calldata callBackData) external view {
        string memory identifier = "FLASH_LOAN_V1";
        
        bytes memory expectedEndodedData = abi.encodePacked(token, amount, callBackData, identifier);

        bytes memory encodedData = abiEncoder.encodeFlashLoanData(token, amount, callBackData);

        assertEq(expectedEndodedData, encodedData, "Encode Flash Loan Data mismatch");
    }

    function testEncodeStakingPoolConfigEncodesCorrctly(address token, uint256 rewardRate, uint256 lockPeriod, uint256 maxStakers) external {
        uint256 time = 1_000_000;
        vm.warp(time);
        uint256 timeForwarded = block.timestamp;
        
        bytes memory expectedEncodedData = abi.encodePacked(token, rewardRate, lockPeriod, maxStakers, timeForwarded);
        bytes memory encodedData = abiEncoder.encodeStakingPoolConfig(token, rewardRate, lockPeriod, maxStakers);

        assertEq(expectedEncodedData, encodedData, "Encoded Staking Pool Config data mismatch");
    }

    function testCreateUserMultiPullHash_EncodesAndHashCorrectly(address user) external view {
        bytes memory data = abi.encodePacked(user);
        bytes32[] memory poolIds = new bytes32[](2);
        poolIds[0] = "0x000";
        poolIds[1] = "0x001";

        for (uint i; i < poolIds.length; i++) {
            data = abi.encodePacked(data, poolIds[i]);
        }

        data = abi.encodePacked(data, "MULTI_POOL_USER");
        bytes32 expectedUserHash = keccak256(data);

        bytes32 userHash = abiEncoder.createUserMultiPullHash(user, poolIds);

        assertEq(expectedUserHash, userHash, "Create User Multi Pull Hash mismatch");
    }

    function testEncodeYieldStrategyEncodesCorrectly(string calldata strategyName) external  {
        address[] memory pools = new address[](2);
        uint256[] memory weights = new uint256[](2);

        pools[0] = makeAddr("Pool1");
        pools[1] = makeAddr("Pool2");

        weights[0] = 100;
        weights[1] = 200;

        // Encode strategy name
        bytes memory nameData = abi.encodePacked(strategyName);

        // Encode pools
        bytes memory poolsData;
        for (uint i; i < pools.length; i++) {
            poolsData = abi.encodePacked(poolsData, pools[i]);
        }

        // Encode weights
        bytes memory weightsData;
        for (uint i = 0; i < weights.length; i++) {
            weightsData = abi.encodePacked(weightsData, weights[i]);
        }

        // Combine everything
        bytes memory ExpectedStrategyData = abi.encodePacked(
            nameData,
            poolsData,
            weightsData,
            "YIELD_STRATEGY_V1"
        );

        bytes memory strategyData = abiEncoder.encodeYieldStrategy(strategyName, pools, weights);

        assertEq(ExpectedStrategyData, strategyData, "Encoded Yield Strategy mismatch");

    }

    function testEncodeYieldStrategyRevertsArraysMismatch(string calldata strategyName) external  {
        address[] memory pools = new address[](2);
        uint256[] memory weights = new uint256[](1);

        pools[0] = makeAddr("Pool1");
        pools[1] = makeAddr("Pool2");

        weights[0] = 100;

        vm.expectRevert(abi.encodeWithSignature("Error(string)",  "Arrays length mismatch"));
        abiEncoder.encodeYieldStrategy(strategyName, pools, weights);

    }

    function testEncodeCrossChainBridgeDataEncodesCorrectly(
        uint256 sourceChain,
        uint256 targetChain,
        address token,
        uint256 amount,
        address recipient
    ) external view {
        bytes memory expectedBridgeData = abi.encodePacked(
            sourceChain,
            targetChain,
            token,
            amount,
            recipient,
            "CROSS_CHAIN_BRIDGE"
        );

        bytes memory bridgeData = abiEncoder.encodeCrossChainBridgeData(sourceChain, targetChain, token, amount, recipient);

        assertEq(expectedBridgeData, bridgeData, "Encode Cross Chain Bridge Data mismatch");
    }

    function testCreateDefiTransactionIdHashCorrectly(
        string calldata txType,
        address user,
        uint256 timestamp,
        uint256 nonce
    ) external view {
        bytes32 expectedTxId = keccak256(
            abi.encodePacked(
                txType,
                user,
                timestamp,
                nonce,
                "DEFI_TX"
            )
        );

        bytes32 txId = abiEncoder.createDefiTransactionId(txType, user, timestamp, nonce);

        assertEq(expectedTxId, txId, "Create Defi Transaction Id");
    }

    function testEncodeStopLossOrderEncodesCorrectly(
        address user,
        address token,
        uint256 amount,
        uint256 stopPrice,
        uint256 triggerPrice
    ) external view {
        bytes memory expectedStopLossData = abi.encodePacked(
            user,
            token,
            amount,
            stopPrice,
            triggerPrice,
            "STOP_LOSS_ORDER"
        );

        bytes memory stopLossData = abiEncoder.encodeStopLossOrder(user, token, amount, stopPrice, triggerPrice);

        assertEq(expectedStopLossData, stopLossData, "Stop loss data mismatch");
    }

    function testEncodeTakeProfitOrderEncodesCorrectly(
        address user,
        address token,
        uint256 amount,
        uint256 takeProfitPrice
    ) external view {
        bytes memory expectedTakeProfitData = abi.encodePacked(
            user,
            token,
            amount,
            takeProfitPrice,
            "TAKE_PROFIT_ORDER"
        );

        bytes memory takeProfitData = abiEncoder.encodeTakeProfitOrder(user, token, amount, takeProfitPrice);

        assertEq(expectedTakeProfitData, takeProfitData, "Encode Take Profit Order mismatch");
    }

    function testEncodeTrailingStopOrderEncodesCorrectly(
        address user,
        address token,
        uint256 amount,
        uint256 trailingPercent,
        uint256 activationPrice
    ) external view {
        bytes memory expectedTrailingStopData = abi.encodePacked(
            user,
            token,
            amount,
            trailingPercent,
            activationPrice,
            "TRAILING_STOP_ORDER"
        );

        bytes memory trailingStopData = abiEncoder.encodeTrailingStopOrder(user, token, amount, trailingPercent, activationPrice);
    
        assertEq(expectedTrailingStopData, trailingStopData, "Trailing stop data mismatch");

    }

}
