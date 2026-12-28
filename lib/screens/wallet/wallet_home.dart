import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import '../../services/ton_wallet_service.dart';
import 'detail_wallet.dart';

class WalletHome extends StatefulWidget {
  final Wallet wallet;
  final bool testnet;

  const WalletHome({super.key, required this.wallet, this.testnet = false});

  @override
  State<WalletHome> createState() => _WalletHomeState();
}

class _WalletHomeState extends State<WalletHome> {
  late final TonWalletService _service;

  @override
  void initState() {
    super.initState();
    _service = TonWalletService(wallet: widget.wallet, testnet: widget.testnet);
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<void> _copyAddress() async {
    await Clipboard.setData(ClipboardData(text: _service.address));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Wallet address copied')));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _service,
      builder: (context, _) {
        return Column(
          children: [
            const SizedBox(height: 25),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailWalletScreen(service: _service),
                    ),
                  );
                },
                child: _walletCard(context),
              ),
            ),
            const SizedBox(height: 15),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TON assets',
                    style: TextStyle(
                      color: Colors.black54,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _service.isLoading ? null : _service.refresh,
                    icon: _service.isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    if (_service.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _service.error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    _tonAssetTile(),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _walletCard(BuildContext context) {
    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipOval(
                child: Container(
                  width: 56,
                  height: 56,
                  color: Colors.blue[700],
                  alignment: Alignment.center,
                  child: const Text(
                    'TON',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TON Wallet',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      widget.testnet ? 'Testnet' : 'Mainnet',
                      style: const TextStyle(color: Colors.black45),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy address',
                onPressed: _copyAddress,
                icon: const Icon(Icons.copy),
              ),
              IconButton(
                tooltip: 'Open wallet',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailWalletScreen(service: _service),
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_forward_ios, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  '${_service.balanceTon} TON',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 36,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (_service.isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _copyAddress,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _service.address,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black45,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.copy, size: 18, color: Colors.black45),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tonAssetTile() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: card(
        child: Row(
          children: [
            ClipOval(
              child: Container(
                width: 50,
                height: 50,
                color: Colors.blue[700],
                alignment: Alignment.center,
                child: const Text(
                  'TON',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Toncoin',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const Text(
                    'Gram (TON)',
                    style: TextStyle(color: Colors.black45),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${_service.balanceTon} TON',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget card({
  double width = double.infinity,
  double padding = 20,
  required Widget child,
}) {
  return Container(
    width: width,
    padding: EdgeInsets.all(padding),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.all(Radius.circular(15)),
    ),
    child: child,
  );
}
