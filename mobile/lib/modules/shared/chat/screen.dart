import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'controller.dart';

class SharedChatScreen extends StatefulWidget {
  const SharedChatScreen({
    required this.controller,
    this.guest = false,
    this.leadId,
    this.projectId,
    this.customerMode = false,
    this.customerName,
    super.key,
  });
  final SharedChatController controller;
  final bool guest, customerMode;
  final String? leadId, projectId, customerName;
  @override
  State<SharedChatScreen> createState() => _ChatState();
}

class _ChatState extends State<SharedChatScreen> {
  final input = TextEditingController();
  Timer? timer;
  String? code, lead, peer, error, title, invite, clientId;
  bool loading = false, sending = false, more = false;
  bool guestInviteVerified = false;
  List<Map<String, dynamic>> rows = [];
  bool get opened =>
      widget.guest ? code != null && guestInviteVerified : lead != null;
  @override
  void initState() {
    super.initState();
    if (!widget.guest) load();
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (opened) load();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  Future<void> load({bool older = false}) async {
    if (loading) return;
    final verifyingGuestInvite =
        widget.guest && code != null && !guestInviteVerified;
    setState(() => loading = true);
    try {
      final data = await widget.controller.request(
        code != null
            ? 'chat.guest'
            : opened
            ? 'chat.history'
            : 'chat.threads',
        code: code,
        lead: lead,
        peer: peer,
        before: older ? rows.last['id'] as int : null,
      );
      if (!mounted) return;
      final list = (data is Map ? data['messages'] : data) as List;
      final items = list.cast<Map<String, dynamic>>();
      setState(() {
        if (verifyingGuestInvite) guestInviteVerified = true;
        if (data is Map) title = data['name'].toString();
        if (!opened) {
          rows = items
              .where(
                (row) =>
                    (widget.projectId == null ||
                        row['projectId'] == widget.projectId) &&
                    (widget.leadId == null || row['leadId'] == widget.leadId),
              )
              .toList();
        } else {
          if (older || rows.isEmpty) more = items.length == 50;
          final ids = items.map((e) => e['id']).toSet();
          rows = older
              ? [...rows, ...items]
              : [...items, ...rows.where((e) => !ids.contains(e['id']))];
        }
        error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          if (verifyingGuestInvite) {
            input.text = code!;
            code = null;
          }
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> send() async {
    if (sending ||
        input.text.trim().isEmpty ||
        (widget.guest && !guestInviteVerified)) {
      return;
    }
    setState(() => sending = true);
    clientId ??= const Uuid().v4();
    try {
      await widget.controller.request(
        code == null ? 'chat.send' : 'chat.guest.send',
        code: code,
        lead: lead,
        body: {
          'clientId': clientId,
          'recipientId': peer,
          'text': input.text.trim(),
        },
      );
      if (!mounted) return;
      input.clear();
      clientId = null;
      await load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> issue(bool revoke) async {
    try {
      final result = await widget.controller.request(
        'chat.invite',
        lead: lead,
        revoke: revoke,
      ) as Map;
      if (mounted) {
        setState(() {
          invite = result['code'] as String?;
          error = revoke ? 'Đã thu hồi mã.' : null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title ?? 'Tin nhắn'),
      actions: [
        if (!widget.guest)
          IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (loading && rows.isEmpty) const LinearProgressIndicator(),
          if (!opened && widget.guest)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextField(
                    controller: input,
                    enabled: !loading,
                    autocorrect: false,
                    onChanged: (_) {
                      if (error != null) setState(() => error = null);
                    },
                    decoration: const InputDecoration(
                      labelText: 'Mã mời từ Sale',
                    ),
                  ),
                  FilledButton(
                    onPressed: loading
                        ? null
                        : () {
                            if (input.text.trim().isEmpty) {
                              setState(() => error = 'Vui lòng nhập mã mời.');
                              return;
                            }
                            setState(() {
                              code = input.text.trim();
                              input.clear();
                              error = null;
                            });
                            load();
                          },
                    child: const Text('Mở trò chuyện'),
                  ),
                ],
              ),
            )
          else if (!opened)
            Expanded(
              child: ListView(
                children: [
                  if (rows.isEmpty && !loading)
                    const Center(child: Text('Chưa có hội thoại')),
                  for (final row in rows)
                    ExpansionTile(
                      title: Text(row['name'].toString()),
                      initiallyExpanded: rows.length == 1,
                      children: [
                        for (final person in row['peers'] as List)
                          ListTile(
                            title: Text(person['displayName'].toString()),
                            subtitle: Text(switch (person['role']) {
                              'GUEST' => 'Khách mời',
                              'CUSTOMER' => 'Khách hàng',
                              'TECHNICIAN' => 'Kỹ thuật',
                              'SALE' => 'Sale',
                              _ => 'Admin',
                            }),
                            onTap: () {
                              setState(() {
                                lead = row['leadId'].toString();
                                peer = person['id']?.toString();
                                title = person['displayName'].toString();
                                rows = [];
                              });
                              load();
                            },
                          ),
                      ],
                    ),
                ],
              ),
            )
          else ...[
            if (lead != null && peer == null)
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => issue(false),
                    child: const Text('Tạo mã mời 7 ngày'),
                  ),
                  TextButton(
                    onPressed: () => issue(true),
                    child: const Text('Thu hồi mã'),
                  ),
                ],
              ),
            if (invite != null) SelectableText(invite!),
            Expanded(
              child: ListView.builder(
                reverse: true,
                itemCount: rows.length + (more ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == rows.length) {
                    return TextButton(
                      onPressed: () => load(older: true),
                      child: const Text('Xem tin trước'),
                    );
                  }
                  final row = rows[index];
                  final mine = row['mine'] == true;
                  return Align(
                    alignment: mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Card(
                      color: mine
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(row['body'].toString()),
                            if (mine)
                              Text(
                                row['readAt'] == null ? 'Đã gửi' : 'Đã đọc',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: input,
                    enabled: !sending,
                    onChanged: (_) => clientId = null,
                    maxLength: 4000,
                    decoration: const InputDecoration(
                      hintText: 'Nhập tin nhắn',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: sending ? null : send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
