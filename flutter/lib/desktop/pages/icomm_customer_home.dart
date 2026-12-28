// iCommDesk: what a customer sees. Added by iComm Solutions, 2026. AGPL-3.0, like the rest.
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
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
          )
        else if (bind.mainIsInstalled())
          const Expanded(
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: _RegularAccessButton())),
        if (onInstall != null || !bind.mainIsInstalled()) const Spacer(),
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

/// On a PC that iComm looks after: one button that makes a strong password for this PC, so we can
/// connect without anybody reading one out. The same button switches it off again.
class _RegularAccessButton extends StatefulWidget {
  const _RegularAccessButton({Key? key}) : super(key: key);

  @override
  State<_RegularAccessButton> createState() => _RegularAccessButtonState();
}

class _RegularAccessButtonState extends State<_RegularAccessButton> {
  bool _isOn = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final isOn =
        await bind.mainGetCommon(key: 'permanent-password-set') == 'true';
    if (mounted) setState(() => _isOn = isOn);
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _isOn ? _showOff : _showOn,
      child: Text(_isOn ? 'Regular access is on' : 'Set up regular access',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13)),
    );
  }

  // Letters and digits that are not mistaken for each other when read out.
  static String _newPassword() {
    const upper = 'ABCDEFGHJKMNPQRTUVWXY';
    const lower = 'abcdefghjkmnpqrtuvwxy';
    const digits = '346789';
    final random = Random.secure();
    String pick(String from) => from[random.nextInt(from.length)];
    return List.generate(
        4,
        (_) =>
            pick(upper) +
            pick(lower) +
            pick(lower) +
            pick(digits)).join('-');
  }

  void _showOn() {
    // Whoever is connected must not be able to give themselves a way back in.
    if (stateGlobal.videoConnCount > 0) {
      showToast('End the remote session first, then do this at the PC.');
      return;
    }
    String? password;
    var error = '';
    var busy = false;
    gFFI.dialogManager.show((setState, close, context) {
      turnOn() async {
        setState(() {
          busy = true;
          error = '';
        });
        var problem = '';
        final fresh = _newPassword();
        if (!await callMainCheckSuperUserPermission()) {
          problem = 'Windows did not give permission, so nothing has changed.';
        } else if (!await bind.mainSetPermanentPasswordWithResult(
            password: fresh)) {
          problem = 'That did not work, so nothing has changed.';
        } else {
          await gFFI.serverModel.setVerificationMethod(kUseBothPasswords);
          await gFFI.serverModel.updatePasswordModel();
          await _refresh();
        }
        setState(() {
          busy = false;
          error = problem;
          if (problem.isEmpty) password = fresh;
        });
      }

      return CustomAlertDialog(
        title: Text(password == null
            ? 'Set up regular access'
            : 'Regular access is on'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: password == null
              ? [
                  const Text(
                      'iComm will be able to connect to this PC at any time, '
                      'without anyone here reading out a password.\n\n'
                      'Only do this if you have agreed it with us. You can '
                      'switch it off here whenever you like.'),
                  if (error.isNotEmpty)
                    Text(error, style: const TextStyle(color: Colors.red))
                        .marginOnly(top: 12),
                ]
              : [
                  const Text('Give this password to iComm. It is for this PC '
                      'only and will not be shown again.'),
                  const SizedBox(height: 12),
                  SelectableText(password!,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w600)),
                ],
        ),
        actions: password == null
            ? [
                dialogButton('Cancel',
                    onPressed: busy ? null : close, isOutline: true),
                dialogButton('Turn on', onPressed: busy ? null : turnOn),
              ]
            : [
                dialogButton('Copy', isOutline: true, onPressed: () {
                  Clipboard.setData(ClipboardData(text: password!));
                  showToast(translate('Copied'));
                }),
                dialogButton('Done', onPressed: close),
              ],
        onCancel: busy ? null : close,
      );
    });
  }

  void _showOff() {
    var error = '';
    gFFI.dialogManager.show((setState, close, context) {
      turnOff() async {
        if (!await bind.mainSetPermanentPasswordWithResult(password: '')) {
          setState(() => error = 'That did not work. Regular access is on.');
          return;
        }
        await gFFI.serverModel.updatePasswordModel();
        await _refresh();
        close();
      }

      return CustomAlertDialog(
        title: const Text('Regular access is on'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('iComm can connect to this PC at any time. If you '
                'switch it off, you will read us a one-time password instead.'),
            if (error.isNotEmpty)
              Text(error, style: const TextStyle(color: Colors.red))
                  .marginOnly(top: 12),
          ],
        ),
        actions: [
          dialogButton('Switch it off', onPressed: turnOff, isOutline: true),
          dialogButton('Leave it on', onPressed: close),
        ],
        onCancel: close,
      );
    });
  }
}
