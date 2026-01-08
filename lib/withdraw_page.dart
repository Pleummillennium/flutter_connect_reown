import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:reown_appkit/reown_appkit.dart';

// Reuse colors or define for this page
class WithdrawColors {
  static const Color background = Color(0xFFE8F0F8);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color grey = Color(0xFF64748B);
  static const Color lightGrey = Color(0xFFF1F5F9);
  static const Color blue = Color(0xFF1E88E5);
  static const Color gold = Color(0xFFEAB308);
}

class WithdrawPage extends StatefulWidget {
  final int robinhoodBalance;
  final String walletAddress;
  final double externalBalance;
  final VoidCallback onDisconnect;

  const WithdrawPage({
    super.key,
    required this.robinhoodBalance,
    required this.walletAddress,
    required this.externalBalance,
    required this.onDisconnect,
  });

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  final TextEditingController _amountController = TextEditingController(text: "500");
  bool _isPending = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setMax() {
    setState(() {
      _amountController.text = widget.robinhoodBalance.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalBalance = widget.robinhoodBalance + widget.externalBalance;

    return Scaffold(
      backgroundColor: WithdrawColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(top: 16),
                decoration: const BoxDecoration(
                  color: WithdrawColors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      _buildBalanceOverview(totalBalance),
                      const SizedBox(height: 32),
                      _buildInRobinhoodSection(),
                      const SizedBox(height: 16),
                      const Icon(Icons.arrow_downward, color: WithdrawColors.grey, size: 24),
                      const SizedBox(height: 16),
                      _buildExternalWalletSection(),
                      const SizedBox(height: 48),
                      _buildWithdrawButton(),
                      const SizedBox(height: 24),
                      _buildFooterLinks(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: WithdrawColors.black),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const Text(
            "Withdraw",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: WithdrawColors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceOverview(double totalBalance) {
    return Column(
      children: [
        const Text(
          "Total Robinhood Coin",
          style: TextStyle(
            fontSize: 14,
            color: WithdrawColors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              totalBalance.toStringAsFixed(0),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: WithdrawColors.black,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.monetization_on, color: WithdrawColors.gold, size: 28),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          "In Robinhood + External Wallet = Total Robinhood Coin",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: WithdrawColors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildInRobinhoodSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "In Robinhood",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Row(
              children: [
                Text(
                  widget.robinhoodBalance.toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.monetization_on, color: WithdrawColors.gold, size: 16),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          "Withdraw",
          style: TextStyle(fontSize: 12, color: WithdrawColors.grey),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: WithdrawColors.lightGrey,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                  ),
                  onChanged: (val) => setState(() {}),
                ),
              ),
              GestureDetector(
                onTap: _setMax,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: WithdrawColors.black,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    "MAX",
                    style: TextStyle(
                      color: WithdrawColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExternalWalletSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "External Wallet",
          style: TextStyle(fontSize: 14, color: WithdrawColors.grey),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: WithdrawColors.lightGrey),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _shortenAddress(widget.walletAddress),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: widget.onDisconnect,
                    child: const Text(
                      "Disconnect",
                      style: TextStyle(color: WithdrawColors.blue, fontSize: 12),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    widget.externalBalance.toStringAsFixed(0),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.monetization_on, color: WithdrawColors.gold, size: 16),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _shortenAddress(String address) {
    if (address.length < 10) return address;
    return "${address.substring(0, 4)}...${address.substring(address.length - 4)}";
  }

  Widget _buildWithdrawButton() {
    final amount = _amountController.text.isEmpty ? "0" : _amountController.text;
    
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isPending ? null : () {
          setState(() => _isPending = true);
          // Simulate withdrawal logic
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              setState(() => _isPending = false);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Withdrawal successful!")),
              );
            }
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: WithdrawColors.black,
          foregroundColor: WithdrawColors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
        ),
        child: Text(
          _isPending ? "Pending..." : "Withdraw ( $amount )",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildFooterLinks() {
    return Column(
      children: [
        GestureDetector(
          onTap: () {},
          child: const Text(
            "How to create a wallet",
            style: TextStyle(color: WithdrawColors.blue, fontSize: 12),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {},
          child: const Text(
            "Terms & Conditions",
            style: TextStyle(color: WithdrawColors.blue, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
