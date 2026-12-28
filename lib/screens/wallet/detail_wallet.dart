import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import '../../services/ton_wallet_service.dart';
import 'wallet_home.dart';

class DetailWalletScreen extends StatelessWidget {
  final TonWalletService service;

  const DetailWalletScreen({super.key, required this.service});

  Future<void> _copyAddress(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: service.address));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('TON address copied')));
  }

  Future<void> _showSendSheet(BuildContext context) async {
    final recipientController = TextEditingController();
    final amountController = TextEditingController();
    final memoController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
          ),
          child: AnimatedBuilder(
            animation: service,
            builder: (context, _) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Send TON',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: recipientController,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Recipient address',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Amount (TON)',
                        helperText: 'Available: ${service.balanceTon} TON',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: memoController,
                      decoration: const InputDecoration(
                        labelText: 'Memo / comment (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (service.error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        service.error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: service.isSending
                          ? null
                          : () async {
                              final recipient = recipientController.text.trim();
                              if (recipient.isEmpty) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                    content: Text('Enter a recipient address'),
                                  ),
                                );
                                return;
                              }
                              try {
                                TonAddress(recipient);
                              } catch (_) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                    content: Text('Enter a valid TON address'),
                                  ),
                                );
                                return;
                              }

                              final hash = await service.sendTon(
                                recipient: recipient,
                                amountTon: amountController.text,
                                memo: memoController.text,
                              );
                              if (hash == null) return;
                              if (!sheetContext.mounted) return;
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'TON transfer broadcast: ${hash.substring(0, hash.length > 12 ? 12 : hash.length)}...',
                                  ),
                                ),
                              );
                            },
                      icon: service.isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send),
                      label: Text(
                        service.isSending ? 'Sending...' : 'Send TON',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );

    recipientController.dispose();
    amountController.dispose();
    memoController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black54,
        title: const Text('TON Wallet'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: service.isLoading ? null : service.refresh,
            icon: service.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: service,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            physics: const BouncingScrollPhysics(),
            children: [
              const SizedBox(height: 25),
              card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                        const Expanded(
                          child: Text(
                            'Toncoin',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        Text(
                          service.testnet ? 'Testnet' : 'Mainnet',
                          style: const TextStyle(color: Colors.black45),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '${service.balanceTon} TON',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 32,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Gram (TON)',
                      style: TextStyle(
                        color: Colors.black45,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () => _copyAddress(context),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blueGrey[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                service.address,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.copy, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (service.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    service.error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              if (service.lastTransactionHash != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Last transaction: ${service.lastTransactionHash}',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: card(
                      child: InkWell(
                        onTap: () => _copyAddress(context),
                        child: const Column(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              child: Icon(Icons.download),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Receive',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: card(
                      child: InkWell(
                        onTap: () => _showSendSheet(context),
                        child: const Column(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.blue,
                              child: Icon(Icons.send, color: Colors.white),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Send',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}
