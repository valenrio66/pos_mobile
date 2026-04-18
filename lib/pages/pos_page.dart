import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/transaction_service.dart';
import 'package:flutter/services.dart';
import '../core/utils/currency_formatter.dart';

class PosPage extends StatefulWidget {
  final List<dynamic> products;
  const PosPage({super.key, required this.products});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  final TransactionService _transactionService = TransactionService();
  final TextEditingController _payController = TextEditingController();

  final Map<int, int> _cart = {};
  bool _isLoading = false;

  String _formatRupiah(num price) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(price);
  }

  void _updateCart(int productId, int delta, int maxStock) {
    setState(() {
      int currentQty = _cart[productId] ?? 0;
      int newQty = currentQty + delta;
      if (newQty > maxStock) return;
      if (newQty <= 0) {
        _cart.remove(productId);
      } else {
        _cart[productId] = newQty;
      }
    });
  }

  // LANGKAH 1: Jalankan Inquiry ke Backend
  Future<void> _handleInquiry() async {
    if (_cart.isEmpty) return;
    setState(() => _isLoading = true);

    List<Map<String, int>> itemsData = _cart.entries
        .map((e) => {"product_id": e.key, "qty": e.value})
        .toList();

    try {
      final inquiryData = await _transactionService.inquiry(itemsData);
      if (mounted) {
        setState(() => _isLoading = false);
        _showPaymentBottomSheet(inquiryData);
      }
    } catch (e) {
      _showSnackBar(e.toString(), Colors.red);
      setState(() => _isLoading = false);
    }
  }

  void _showPaymentBottomSheet(Map<String, dynamic> data) {
    _payController.text = CurrencyInputFormatter.formatNumber(
      data['total_price'],
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Konfirmasi Pembayaran',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 32),
            ...data['items'].map((item) {
              final prod = widget.products.firstWhere(
                (p) => p['id'] == item['product_id'],
              );
              return ListTile(
                title: Text(prod['name']),
                subtitle: Text(
                  '${item['qty']} x ${_formatRupiah(item['price_at_buy'])}',
                ),
                trailing: Text(_formatRupiah(item['subtotal'])),
              );
            }),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Harga',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  _formatRupiah(data['total_price']),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Color(0xFFFF6D00),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _payController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                CurrencyInputFormatter(),
              ],
              decoration: InputDecoration(
                labelText: 'Jumlah Bayar (Tunai)',
                prefixText: 'Rp ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => _handlePaymentValidation(data['total_price']),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6D00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'PROSES BAYAR',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _handlePaymentValidation(int totalPrice) {
    int paidAmount = int.tryParse(_payController.text.replaceAll('.', '')) ?? 0;

    if (paidAmount < totalPrice) {
      _showWarningBottomSheet(
        title: 'Uang Kurang',
        message:
            'Nominal yang dimasukkan kurang ${_formatRupiah(totalPrice - paidAmount)}',
      );
    } else {
      _handleCheckout(paidAmount);
    }
  }

  void _showWarningBottomSheet({
    required String title,
    required String message,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'PERBAIKI NOMINAL',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleCheckout(int paidAmount) async {
    Navigator.pop(context);
    setState(() => _isLoading = true);

    List<Map<String, int>> itemsData = _cart.entries
        .map((e) => {"product_id": e.key, "qty": e.value})
        .toList();

    try {
      final result = await _transactionService.checkout(
        items: itemsData,
        paidAmount: paidAmount,
      );
      if (mounted) {
        setState(() {
          _cart.clear();
          _isLoading = false;
        });
        _showSuccessReceipt(result);
      }
    } catch (e) {
      _showSnackBar(e.toString(), Colors.red);
      setState(() => _isLoading = false);
    }
  }

  void _showSuccessReceipt(Map<String, dynamic> data) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Transaksi Berhasil',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'No. Nota: ${data['transaction_no']}',
              style: const TextStyle(color: Colors.grey),
            ),
            const Divider(height: 32),
            Text(
              _formatRupiah(data['total_price']),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFFFF6D00),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context, true);
                },
                child: const Text('Selesai'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg.replaceAll('Exception: ', '')),
        backgroundColor: color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Kasir POS',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E293B),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: widget.products.isEmpty
          ? const Center(child: Text("Produk tidak ditemukan"))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 100, top: 16),
              itemCount: widget.products.length,
              itemBuilder: (context, index) {
                final product = widget.products[index];
                final int productId = product['id'];
                final int qty = _cart[productId] ?? 0;

                return _buildProductItem(product, qty);
              },
            ),
      bottomSheet: _cart.isEmpty ? null : _buildInquiryBar(),
    );
  }

  Widget _buildProductItem(dynamic product, int qty) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.orange.shade50,
            child: Text(
              product['name'][0],
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product['name'],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  _formatRupiah(product['price']),
                  style: const TextStyle(color: Colors.orange, fontSize: 13),
                ),
              ],
            ),
          ),
          qty == 0
              ? IconButton(
                  onPressed: () =>
                      _updateCart(product['id'], 1, product['stock']),
                  icon: const Icon(
                    Icons.add_shopping_cart,
                    color: Colors.orange,
                  ),
                )
              : Row(
                  children: [
                    IconButton(
                      onPressed: () =>
                          _updateCart(product['id'], -1, product['stock']),
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: Colors.red,
                      ),
                    ),
                    Text(
                      '$qty',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: () =>
                          _updateCart(product['id'], 1, product['stock']),
                      icon: const Icon(
                        Icons.add_circle_outline,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildInquiryBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${_cart.length} Item Terpilih',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: _isLoading ? null : _handleInquiry,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      'CEK TOTAL',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
