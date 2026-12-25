import 'package:flutter/material.dart';

import 'controller.dart';

class SaleOwnerScreen extends StatefulWidget {
  const SaleOwnerScreen({super.key, required this.controller});
  final SaleProjectHandoverController controller;
  @override
  State<SaleOwnerScreen> createState() => _OwnerState();
}

class _OwnerState extends State<SaleOwnerScreen> {
  final name = TextEditingController(),
      address = TextEditingController(),
      floors = TextEditingController();
  Map<String, Object?>? selected;
  String? message, username;
  bool busy = false;
  late final projects = widget.controller.loadFeature(
    'sale.projects',
    queryParameters: {'stage': 'HANDOVER', 'pageSize': 100},
  );
  @override
  void dispose() {
    name.dispose();
    address.dispose();
    floors.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final count = int.tryParse(floors.text);
    if (count == null ||
        count < 1 ||
        count > 100 ||
        name.text.trim().isEmpty ||
        address.text.trim().isEmpty) {
      setState(() => message = 'Nhập họ tên, địa chỉ và số tầng từ 1 đến 100.');
      return;
    }
    setState(() => busy = true);
    final result = await widget.controller.submitModel(
      'sale.owner',
      pathParameters: {'projectId': selected!['projectId'].toString()},
      data: {
        'fullName': name.text,
        'address': address.text,
        'floorCount': count,
      },
    );
    if (mounted) {
      setState(() {
        busy = false;
        message = result.error ?? 'Đã gửi địa chỉ để khách xác nhận.';
        if (result.error == null) {
          username = (result.data as Map)['username'] as String?;
          selected = null;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thông tin chủ nhà')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (selected == null && message == null)
          FutureBuilder(
            future: projects,
            builder: (context, snapshot) {
              final result = snapshot.data;
              if (result == null) return const LinearProgressIndicator();
              final rows = result.records.where(
                (r) =>
                    r['addressStatus'] == 'PENDING' ||
                    r['addressStatus'] == 'CHANGES_REQUESTED',
              );
              if (rows.isEmpty) {
                return Text(result.error ?? 'Chưa có hồ sơ cần xử lý.');
              }
              return Column(
                children: [
                  for (final row in rows)
                    ListTile(
                      title: Text(row['ownerName'].toString()),
                      subtitle: Text(row['address'].toString()),
                      onTap: () {
                        setState(() {
                          selected = row;
                          name.text = row['ownerName'].toString();
                          address.text = row['address'].toString();
                        });
                      },
                    ),
                ],
              );
            },
          ),
        if (selected != null) ...[
          if (selected!['addressNote'] != null)
            Text('Khách đề nghị sửa: ${selected!['addressNote']}'),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Họ tên'),
          ),
          TextField(
            controller: address,
            decoration: const InputDecoration(labelText: 'Địa chỉ công trình'),
          ),
          TextField(
            controller: floors,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Số tầng'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : save,
            child: const Text('Lưu thông tin và gửi xác nhận'),
          ),
        ],
        if (message != null) Text(message!),
        if (username != null) ...[
          const Text(
            'Bàn giao riêng cho khách tên đăng nhập và mật khẩu ban đầu.',
          ),
          SelectableText(username!),
          const SelectableText('1234567890'),
        ],
      ],
    ),
  );
}
