// iCommDesk: what a customer sees. Added by iComm Solutions, 2026. AGPL-3.0, like the rest.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:provider/provider.dart';

const double kIcommCustomerWidth = 340;
const String kIcommPhone = '01604 931 212';

/// The ID and one-time password, big enough to read out on the phone.
class IcommCustomerCard extends StatelessWidget {
  const IcommCustomerCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall?.color;
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Consumer<ServerModel>(builder: (context, model, _) {
        final oneTime = model.approveMode != 'click' &&
            model.verificationMethod != kUsePermanentPassword;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Read these to us',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('We can only connect once you have.',
                  style: TextStyle(fontSize: 13.5, color: muted)),
              const SizedBox(height: 14),
              _Field(label: 'Your ID', controller: model.serverId),
              const SizedBox(height: 10),
              _Field(
                label: 'One-time password',
                controller: model.serverPasswd,
                copyable: oneTime,
                onRefresh:
                    oneTime ? () => bind.mainUpdateTemporaryPassword() : null,
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E6),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF0C36D)),
                ),
                child: const Text(
                  'Only give these to iComm while you are on the phone to us on '
                  '$kIcommPhone. If someone rang you out of the blue, hang up.',
                  style: TextStyle(
                      fontSize: 12.5, height: 1.4, color: Color(0xFF1D1D1F)),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final VoidCallback? onRefresh;
  final bool copyable;

  const _Field(
      {required this.label,
      required this.controller,
      this.onRefresh,
      this.copyable = true});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = Theme.of(context).textTheme.bodySmall?.color;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2A3440) : const Color(0xFFEFF6FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 13, color: muted)),
              const SizedBox(height: 2),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (_, v, __) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    v.text.isEmpty ? '...' : v.text,
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onRefresh != null)
          IconButton(
            tooltip: 'New password',
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: onRefresh,
          ),
        if (copyable)
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy_rounded, size: 19),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: controller.text));
              showToast(translate('Copied'));
            },
          ),
      ]),
    );
  }
}

/// Settings, the optional install link, and Close.
class IcommCustomerFooter extends StatelessWidget {
  final VoidCallback? onInstall;

  const IcommCustomerFooter({Key? key, this.onInstall}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 20, 4),
      child: Row(children: [
        IconButton(
          tooltip: translate('Settings'),
          icon: const Icon(Icons.settings_outlined, size: 20),
          onPressed: DesktopTabPage.onAddSetting,
        ),
        if (onInstall != null)
          TextButton(
            onPressed: onInstall,
            child: const Text('Keep on this PC'),
          ),
        const Spacer(),
        OutlinedButton(
          onPressed: () {
            SystemNavigator.pop();
            // https://github.com/flutter/flutter/issues/66631
            if (isWindows) {
              exit(0);
            }
          },
          child: const Text('Close'),
        ),
      ]),
    );
  }
}
