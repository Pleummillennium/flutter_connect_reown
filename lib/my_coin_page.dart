import 'package:flutter/material.dart';
import 'package:reown_appkit/reown_appkit.dart';
import 'package:http/http.dart' as http;
import 'package:get_it/get_it.dart';
import 'package:reown_appkit/modal/widgets/modal_provider.dart';
import 'package:reown_appkit/modal/widgets/modal_container.dart';
import 'package:reown_appkit/modal/services/explorer_service/i_explorer_service.dart';
import 'package:reown_appkit/modal/widgets/widget_stack/i_widget_stack.dart';
import 'withdraw_page.dart';

// Design Colors from Figma
class AppColors {
  static const Color background = Color(0xFFF9FAFB);
  static const Color white = Color(0xFFFFFFFF);
  static const Color primaryPurple = Color(0xFF7C3AED);
  static const Color secondaryPurple = Color(0xFFA855F7);
  static const Color softPurple = Color(0xFFD8B4FE);
  static const Color lightPurple = Color(0xFFF3E8FF);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFE5E7EB);
  static const Color itemBackground = Color(0xFFF3F4F6);
  static const Color linkBlue = Color(0xFF007AFF);
  static const Color gold = Color(0xFFEAB308);
}

class MyCoinPage extends StatefulWidget {
  final VoidCallback? onConnectWallet;
  final VoidCallback? onBack;
  final bool isWalletConnected;
  final String? walletAddress;
  final double externalWalletBalance;

  const MyCoinPage({
    super.key,
    this.onConnectWallet,
    this.onBack,
    this.isWalletConnected = false,
    this.walletAddress,
    this.externalWalletBalance = 0,
  });

  @override
  State<MyCoinPage> createState() => _MyCoinPageState();
}

class _MyCoinPageState extends State<MyCoinPage> {
  // Mock data - replace with actual data
  int purplePoints = 480;
  int pointsNeeded = 520;
  int robinhoodCoins = 1000;
  int coinBalance = 1000;
  int robinhoodWalletBalance = 1000;

  // Reown SDK
  ReownAppKitModal? _appKitModal;
  bool _isInitialized = false;
  bool _isWalletConnected = false;
  bool _isModalOpen = false;
  bool _isSigning = false;
  String? _walletAddress;
  String? _signature;
  BigInt _externalBalance = BigInt.zero;
  Web3Client? _web3client;

  static const String _rpcUrl = 'https://rpc.apechain.com/http';

  @override
  void initState() {
    super.initState();
    _initWeb3Client();
    _initializeReownAppKit();
  }

  void _initWeb3Client() {
    _web3client = Web3Client(_rpcUrl, http.Client());
  }

  Future<void> _initializeReownAppKit() async {
    try {
      _appKitModal = ReownAppKitModal(
        context: context,
        projectId: 'ca221e0cb470bd7c95a9e849d71c340b',
        metadata: const PairingMetadata(
          name: 'RBH Coin',
          description: 'RBH Coin Wallet App',
          url: 'https://reown.com',
          icons: ['https://reown.com/favicon.ico'],
          redirect: Redirect(
            native: 'flutterrbhprivy://',
            universal: 'https://reown.com/exampleapp',
          ),
        ),
        optionalNamespaces: {
          'eip155': RequiredNamespace(
            chains: ['eip155:33139'],
            methods: [
              'eth_sendTransaction',
              'eth_signTransaction',
              'eth_sign',
              'personal_sign',
              'eth_signTypedData',
            ],
            events: ['chainChanged', 'accountsChanged'],
          ),
        },
      );

      await _appKitModal!.init();
      _appKitModal!.addListener(_onModalUpdate);

      setState(() {
        _isInitialized = true;
      });

      debugPrint('Reown AppKit initialized successfully');
    } catch (e) {
      debugPrint('Error initializing Reown AppKit: $e');
    }
  }

  void _onModalUpdate() {
    final isConnected = _appKitModal?.isConnected ?? false;
    final address = _getWalletAddress();
    
    debugPrint('Modal Update: isConnected=$isConnected, address=$address, _isModalOpen=$_isModalOpen');

    if (isConnected != _isWalletConnected || address != _walletAddress) {
      setState(() {
        _isWalletConnected = isConnected;
        _walletAddress = address;
      });

      // Close modal and trigger signing ONLY when both connected AND address is available
      if (isConnected && address != null && _isModalOpen) {
        debugPrint('Triggering automatic signing flow...');
        _isModalOpen = false; // Mark as handled
        Navigator.of(context).pop();
        
        // Automatically trigger signing after modal closes
        Future.delayed(const Duration(milliseconds: 500), () {
          _signMessage();
        });
      }

      if (isConnected && address != null) {
        _fetchBalance(address);
      } else if (!isConnected) {
        setState(() {
          _externalBalance = BigInt.zero;
          _signature = null; // Clear signature on disconnect
        });
      }
    }
  }

  String? _getWalletAddress() {
    try {
      final session = _appKitModal?.session;
      if (session != null) {
        final accounts = session.getAccounts();
        if (accounts != null && accounts.isNotEmpty) {
          final account = accounts.first;
          final parts = account.split(':');
          if (parts.length >= 3) {
            return parts[2];
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting address: $e');
    }
    return null;
  }

  Future<void> _fetchBalance(String address) async {
    if (_web3client == null) return;

    try {
      final ethereumAddress = EthereumAddress.fromHex(address);
      final balance = await _web3client!.getBalance(ethereumAddress);

      setState(() {
        _externalBalance = balance.getInWei;
      });
    } catch (e) {
      debugPrint('Error fetching balance: $e');
    }
  }

  Future<void> _signMessage() async {
    if (_isSigning || !_isWalletConnected || _walletAddress == null || _appKitModal == null) {
      if (!_isSigning && !_isWalletConnected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please connect your wallet first')),
        );
      }
      return;
    }

    _isSigning = true;
    try {
      final message = 'Confirming connection to RBH Coin at ${DateTime.now().toIso8601String()}';
      final session = _appKitModal!.session;
      if (session == null) {
        debugPrint('Sign error: session is null');
        return;
      }
      
      // Use personal_sign method
      final signature = await _appKitModal!.request(
        topic: session.topic,
        chainId: 'eip155:33139', // ApeChain
        request: SessionRequestParams(
          method: 'personal_sign',
          params: [
            message,
            _walletAddress,
          ],
        ),
      );

      if (mounted) {
        setState(() {
          _signature = signature.toString();
        });
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Signature Successful'),
            content: SingleChildScrollView(
              child: SelectableText('Signature:\n$signature'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Signing failed: $e')),
        );
      }
    } finally {
      _isSigning = false;
    }
  }

  Future<void> _connectWallet() async {
    if (_appKitModal == null) return;

    try {
      // Bypassing the default bottom sheet logic and simulating a tablet-style dialog.
      // We must manually initialize/reset services that openModalView would normally handle.
      final explorerService = GetIt.I<IExplorerService>();
      final widgetStack = GetIt.I<IWidgetStack>();
      
      // Reset explorer search and stack to avoid state leaks from previous opens
      explorerService.search(query: null);
      widgetStack.clear();
      
      _isModalOpen = true;
      await showDialog(
        context: context,
        useSafeArea: true,
        barrierDismissible: true,
        builder: (context) {
          return Center(
            child: Container(
              constraints: const BoxConstraints(
                maxWidth: 360,
                maxHeight: 600,
              ),
              margin: const EdgeInsets.all(24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: MediaQuery(
                  // Force tablet mode to get centered dialog UI from internal components
                  data: MediaQuery.of(context).copyWith(
                    size: const Size(1000, 1000),
                    viewInsets: const EdgeInsets.only(bottom: 16),
                  ),
                  child: ModalProvider(
                    instance: _appKitModal!,
                    child: ReownAppKitModalTheme(
                      themeData: ReownAppKitModalThemeData(
                        radiuses: const ReownAppKitModalRadiuses(
                          radiusM: 24,
                          radiusXS: 8,
                          radiusS: 12,
                          radiusL: 16,
                          radius3XL: 32,
                        ),
                        lightColors: ReownAppKitModalColors.lightMode.copyWith(
                          accent100: AppColors.primaryPurple,
                        ),
                      ),
                      child: const Material(
                        color: Colors.transparent,
                        child: ModalContainer(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
      _isModalOpen = false;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open wallet modal: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _appKitModal?.removeListener(_onModalUpdate);
    _appKitModal?.dispose();
    _web3client?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ReownAppKitModalTheme(
      themeData: ReownAppKitModalThemeData(
        radiuses: const ReownAppKitModalRadiuses(
          radiusM: 32,
          radiusXS: 8,
          radiusS: 12,
          radiusL: 20,
          radius3XL: 40,
        ),
        lightColors: ReownAppKitModalColors.lightMode.copyWith(
          accent100: AppColors.primaryPurple,
          background125: AppColors.white,
          background100: AppColors.white,
        ),
        darkColors: ReownAppKitModalColors.darkMode.copyWith(
          accent100: AppColors.primaryPurple,
        ),
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPurplePointCard(),
                      const SizedBox(height: 16),
                      _buildRobinhoodCoinCard(),
                      const SizedBox(height: 24),
                      _buildActionButtons(),
                      const SizedBox(height: 24),
                      _buildHistorySection(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Title aligned left
          const Expanded(
            child: Text(
              'My Coin',
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          // Help icon
          GestureDetector(
            onTap: () {
              // Show help
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              child: const Icon(
                Icons.description_outlined,
                color: AppColors.textSecondary,
                size: 24,
              ),
            ),
          ),
          // Settings icon
          GestureDetector(
            onTap: () {
              // Show settings
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              child: const Icon(
                Icons.help_outline,
                color: AppColors.textSecondary,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurplePointCard() {
    final progress = purplePoints / (purplePoints + pointsNeeded);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Purple Point',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lightPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 14,
                      color: AppColors.primaryPurple,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Info',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primaryPurple,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Points value
          Row(
            children: [
              // Purple coin icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryPurple, AppColors.secondaryPurple],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryPurple.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'P',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                purplePoints.toString(),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Progress bar
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.lightPurple,
              borderRadius: BorderRadius.circular(6),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryPurple, AppColors.secondaryPurple],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Points needed button
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.softPurple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '$pointsNeeded Points needed',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRobinhoodCoinCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          const Text(
            'Robinhood Coin',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          // Coin value
          Row(
            children: [
              // Gold coin icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.gold,
                      AppColors.gold.withOpacity(0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.star,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _formatNumber(robinhoodCoins),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Details list
          _buildCoinDetailRow('Coin Balance', _formatNumber(coinBalance)),
          const Divider(height: 24, color: AppColors.border),
          _buildCoinDetailRow('Robinhood Wallet', _formatNumber(robinhoodWalletBalance)),
          const Divider(height: 24, color: AppColors.border),
          _buildExternalWalletRow(),
        ],
      ),
    );
  }

  Widget _buildCoinDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildExternalWalletRow() {
    final balanceInEther = _externalBalance > BigInt.zero
        ? EtherAmount.fromBigInt(EtherUnit.wei, _externalBalance).getValueInUnit(EtherUnit.ether)
        : 0.0;
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Text(
              'External Wallet',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            if (_signature != null)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.green.withOpacity(0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle, size: 10, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(
                        'Verified',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        Row(
          children: [
            if (_isWalletConnected && _walletAddress != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${_walletAddress!.substring(0, 4)}...${_walletAddress!.substring(_walletAddress!.length - 4)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            Text(
              _isWalletConnected 
                  ? balanceInEther.toStringAsFixed(4)
                  : '0',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _isWalletConnected 
                  ? () => _appKitModal?.disconnect()
                  : _connectWallet,
              child: Text(
                _isWalletConnected ? 'Disconnect' : 'Connect Wallet',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.linkBlue,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildActionButton(
          icon: Icons.card_giftcard,
          label: 'Privilege',
          onTap: () {},
        ),
        _buildActionButton(
          icon: Icons.how_to_vote,
          label: 'Vote',
          onTap: () {},
        ),
        _buildActionButton(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Withdraw',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => WithdrawPage(
                  robinhoodBalance: robinhoodWalletBalance,
                  walletAddress: _walletAddress ?? '0xcb...bfae',
                  externalBalance: _externalBalance > BigInt.zero
                      ? EtherAmount.fromBigInt(EtherUnit.wei, _externalBalance).getValueInUnit(EtherUnit.ether)
                      : 0.0,
                  onDisconnect: () {
                    _appKitModal?.disconnect();
                    Navigator.of(context).pop();
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.lightPurple,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                icon,
                color: AppColors.primaryPurple,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Point&Coin History',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildHistoryItem(
                title: 'Points Earned',
                subtitle: 'From shopping',
                date: '08 Jan',
                amount: '+50',
                isPositive: true,
              ),
              const Divider(height: 1, color: AppColors.border),
              _buildHistoryItem(
                title: 'Coin Redeemed',
                subtitle: 'For voucher',
                date: '05 Jan',
                amount: '-100',
                isPositive: false,
              ),
              const Divider(height: 1, color: AppColors.border),
              _buildHistoryItem(
                title: 'Points Earned',
                subtitle: 'Daily check-in',
                date: '01 Jan',
                amount: '+10',
                isPositive: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem({
    required String title,
    required String subtitle,
    required String date,
    required String amount,
    required bool isPositive,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isPositive 
                  ? Colors.green.withOpacity(0.1)
                  : Colors.red.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                isPositive ? Icons.add : Icons.remove,
                color: isPositive ? Colors.green : Colors.red,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isPositive ? Colors.green : Colors.red,
                ),
              ),
              Text(
                date,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }
}
