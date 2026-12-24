import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/admin_models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';
import 'admin_shell.dart';

class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => AdminPage(
        title: 'Platform settings',
        body: Loader<PlatformSettings>(
          load: adminApi(context).settings,
          builder: (context, s, reload) => _SettingsForm(key: ValueKey(s.updatedAt), settings: s, onSaved: reload),
        ),
      );
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({super.key, required this.settings, required this.onSaved});
  final PlatformSettings settings;
  final Future<void> Function() onSaved;
  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _form = GlobalKey<FormState>();
  late final _commission = TextEditingController(text: widget.settings.commissionPercent);
  late final _fee = TextEditingController(text: widget.settings.emergencyFee);
  late bool _emergency = widget.settings.emergencyEnabled;
  late final _minPayout = TextEditingController(text: widget.settings.minPayout);
  late final _debtLimit = TextEditingController(text: widget.settings.commissionDebtLimit);
  late final _reward = TextEditingController(text: widget.settings.referralReward);
  late final _welcome = TextEditingController(text: widget.settings.referralWelcomeCredit);
  late final _minBooking = TextEditingController(text: widget.settings.referralMinBooking);
  late final _maxDiscount = TextEditingController(text: widget.settings.maxDiscountPercent);
  late bool _reminderSms = widget.settings.reminderSmsEnabled;
  late final _grace = TextEditingController(text: '${widget.settings.noShowGraceMinutes}');
  late bool _cancelFees = widget.settings.cancellationFeeEnabled;
  late final _freeMinutes = TextEditingController(text: '${widget.settings.cancellationFreeMinutes}');
  late final _window = TextEditingController(text: '${widget.settings.cancellationWindowMinutes}');
  late final _lateFee = TextEditingController(text: widget.settings.lateCancellationFee);
  late final _onTheWayFee = TextEditingController(text: widget.settings.onTheWayCancellationFee);
  late bool _tips = widget.settings.tipsEnabled;
  late final _tipMax = TextEditingController(text: widget.settings.tipMaxAmount);
  late final _tipDays = TextEditingController(text: '${widget.settings.tipWindowDays}');
  late bool _guarantee = widget.settings.guaranteeEnabled;
  late final _guaranteeDays = TextEditingController(text: '${widget.settings.guaranteeDays}');
  late bool _skills = widget.settings.skillTestEnabled;
  late final _skillQuestions = TextEditingController(text: '${widget.settings.skillTestQuestions}');
  late final _skillPass = TextEditingController(text: '${widget.settings.skillTestPassPercent}');
  late final _skillRetry = TextEditingController(text: '${widget.settings.skillTestRetryHours}');
  late final _offerMinutes = TextEditingController(text: '${widget.settings.offerExpiryMinutes}');
  bool _saving = false;

  String? _number(String? v, {double max = 1e9}) {
    final n = double.tryParse((v ?? '').trim());
    if (n == null || n < 0 || n > max) return max <= 100 ? 'Enter 0 to ${max.toInt()}' : 'Enter a positive amount';
    return null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final s = widget.settings;
    final changes = <String, dynamic>{
      if (_commission.text.trim() != s.commissionPercent) 'commission_percent': _commission.text.trim(),
      if (_fee.text.trim() != s.emergencyFee) 'emergency_fee': _fee.text.trim(),
      if (_emergency != s.emergencyEnabled) 'emergency_enabled': _emergency,
      if (_minPayout.text.trim() != s.minPayout) 'min_payout': _minPayout.text.trim(),
      if (_debtLimit.text.trim() != s.commissionDebtLimit) 'commission_debt_limit': _debtLimit.text.trim(),
      if (_reward.text.trim() != s.referralReward) 'referral_reward': _reward.text.trim(),
      if (_welcome.text.trim() != s.referralWelcomeCredit) 'referral_welcome_credit': _welcome.text.trim(),
      if (_minBooking.text.trim() != s.referralMinBooking) 'referral_min_booking': _minBooking.text.trim(),
      if (_maxDiscount.text.trim() != s.maxDiscountPercent) 'max_discount_percent': _maxDiscount.text.trim(),
      if (_reminderSms != s.reminderSmsEnabled) 'reminder_sms_enabled': _reminderSms,
      if (_grace.text.trim() != '${s.noShowGraceMinutes}') 'no_show_grace_minutes': int.parse(_grace.text.trim()),
      if (_cancelFees != s.cancellationFeeEnabled) 'cancellation_fee_enabled': _cancelFees,
      if (_freeMinutes.text.trim() != '${s.cancellationFreeMinutes}')
        'cancellation_free_minutes': int.parse(_freeMinutes.text.trim()),
      if (_window.text.trim() != '${s.cancellationWindowMinutes}')
        'cancellation_window_minutes': int.parse(_window.text.trim()),
      if (_lateFee.text.trim() != s.lateCancellationFee) 'late_cancellation_fee': _lateFee.text.trim(),
      if (_onTheWayFee.text.trim() != s.onTheWayCancellationFee)
        'on_the_way_cancellation_fee': _onTheWayFee.text.trim(),
      if (_tips != s.tipsEnabled) 'tips_enabled': _tips,
      if (_tipMax.text.trim() != s.tipMaxAmount) 'tip_max_amount': _tipMax.text.trim(),
      if (_tipDays.text.trim() != '${s.tipWindowDays}') 'tip_window_days': int.parse(_tipDays.text.trim()),
      if (_guarantee != s.guaranteeEnabled) 'guarantee_enabled': _guarantee,
      if (_guaranteeDays.text.trim() != '${s.guaranteeDays}') 'guarantee_days': int.parse(_guaranteeDays.text.trim()),
      if (_skills != s.skillTestEnabled) 'skill_test_enabled': _skills,
      if (_skillQuestions.text.trim() != '${s.skillTestQuestions}')
        'skill_test_questions': int.parse(_skillQuestions.text.trim()),
      if (_skillPass.text.trim() != '${s.skillTestPassPercent}')
        'skill_test_pass_percent': int.parse(_skillPass.text.trim()),
      if (_skillRetry.text.trim() != '${s.skillTestRetryHours}')
        'skill_test_retry_hours': int.parse(_skillRetry.text.trim()),
      if (_offerMinutes.text.trim() != '${s.offerExpiryMinutes}')
        'offer_expiry_minutes': int.parse(_offerMinutes.text.trim()),
    };
    if (changes.isEmpty) return;
    if (changes.containsKey('commission_percent') &&
        !await confirm(context, 'Change commission?',
            'New bookings will be charged ${_commission.text.trim()}% instead of ${s.commissionPercent}%. '
                'Existing bookings keep their rate. This is recorded in the audit log.',
            ok: 'Change')) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    final r = await runAction(context, () => adminApi(context).updateSettings(changes), success: 'Settings saved.');
    if (mounted) setState(() => _saving = false);
    if (r != null) await widget.onSaved();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextFormField(
                key: const Key('commission-percent'),
                controller: _commission,
                decoration: const InputDecoration(labelText: 'Commission %', helperText: 'Taken from each completed booking'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => _number(v, max: 100),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('emergency-fee'),
                controller: _fee,
                decoration: const InputDecoration(labelText: 'Emergency fee (Rs)', helperText: 'Added to urgent jobs'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _number,
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Emergency jobs enabled'),
                value: _emergency,
                onChanged: (v) => setState(() => _emergency = v),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('min-payout'),
                controller: _minPayout,
                decoration: const InputDecoration(
                    labelText: 'Minimum payout (Rs)', helperText: 'Smallest balance a worker can ask to be paid'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('commission-debt-limit'),
                controller: _debtLimit,
                decoration: const InputDecoration(
                    labelText: 'Commission debt limit (Rs)',
                    helperText: 'Workers who owe more cash commission cannot send offers until they pay. 0 = no limit'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('offer-expiry-minutes'),
                controller: _offerMinutes,
                decoration: const InputDecoration(
                    labelText: 'Offer timer (minutes)',
                    helperText: "A worker's offer disappears if the customer does not answer in this time. 0 = no timer",
                    helperMaxLines: 2),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 0 || n > 1440 ? 'Enter 0 to 1440' : null;
                },
              ),
              const SizedBox(height: 24),
              Text('Invites and discounts', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('referral-reward'),
                controller: _reward,
                decoration: const InputDecoration(labelText: 'Invite reward (Rs)', helperText: 'Given to the inviter when their friend pays a first booking. 0 = off', helperMaxLines: 2),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('referral-welcome'),
                controller: _welcome,
                decoration: const InputDecoration(labelText: 'Welcome credit (Rs)', helperText: 'Credit a new customer gets for signing up with an invite code', helperMaxLines: 2),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('referral-min-booking'),
                controller: _minBooking,
                decoration: const InputDecoration(labelText: 'Smallest first booking for a reward (Rs)', helperText: 'The first booking of the invited friend must be at least this much', helperMaxLines: 2),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('max-discount'),
                controller: _maxDiscount,
                decoration: const InputDecoration(labelText: 'Largest discount (% of a booking)', helperText: 'Promo codes and credit together never take off more than this', helperMaxLines: 2),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => _number(v, max: 90),
              ),
              const SizedBox(height: 24),
              Text('Reminders and no-shows', style: Theme.of(context).textTheme.titleMedium),
              SwitchListTile(
                key: const Key('reminder-sms'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Also send the one-hour reminder by SMS'),
                subtitle: const Text('Costs money per message. In-app and push reminders are always sent.'),
                value: _reminderSms,
                onChanged: (v) => setState(() => _reminderSms = v),
              ),
              TextFormField(
                key: const Key('no-show-grace'),
                controller: _grace,
                decoration: const InputDecoration(
                    labelText: 'No-show wait (minutes)',
                    helperText: 'How long after the start (or after the worker arrives) a no-show can be reported',
                    helperMaxLines: 2),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 10 || n > 180 ? 'Enter 10 to 180' : null;
                },
              ),
              const SizedBox(height: 24),
              Text('Late cancellations', style: Theme.of(context).textTheme.titleMedium),
              SwitchListTile(
                key: const Key('cancel-fees-enabled'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Charge customers who cancel late'),
                subtitle: const Text('The fee goes to the worker, less commission. Workers never pay it.'),
                value: _cancelFees,
                onChanged: (v) => setState(() => _cancelFees = v),
              ),
              TextFormField(
                key: const Key('cancel-free-minutes'),
                controller: _freeMinutes,
                decoration: const InputDecoration(
                    labelText: 'Free right after booking (minutes)',
                    helperText: 'Cancelling this soon after booking is always free'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 0 || n > 60 ? 'Enter 0 to 60' : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('cancel-window'),
                controller: _window,
                decoration: const InputDecoration(
                    labelText: 'Late if cancelled within (minutes before the start)',
                    helperText: 'Cancelling earlier than this is free', helperMaxLines: 2),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 15 || n > 1440 ? 'Enter 15 to 1440' : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('late-cancel-fee'),
                controller: _lateFee,
                decoration: const InputDecoration(
                    labelText: 'Late cancellation fee (Rs)', helperText: 'Before the worker sets off. 0 = off'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => _number(v, max: 5000),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('on-the-way-cancel-fee'),
                controller: _onTheWayFee,
                decoration: const InputDecoration(
                    labelText: 'Fee once the worker is on the way (Rs)', helperText: 'Or has arrived. 0 = off'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => _number(v, max: 5000),
              ),
              const SizedBox(height: 24),
              Text('Tips', style: Theme.of(context).textTheme.titleMedium),
              SwitchListTile(
                key: const Key('tips-enabled'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Customers can tip workers'),
                subtitle: const Text('The whole tip goes to the worker. KaamNow takes no commission.'),
                value: _tips,
                onChanged: (v) => setState(() => _tips = v),
              ),
              TextFormField(
                key: const Key('tip-max'),
                controller: _tipMax,
                decoration: const InputDecoration(labelText: 'Largest tip for one job (Rs)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  return n == null || n < 100 || n > 50000 ? 'Enter 100 to 50000' : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('tip-days'),
                controller: _tipDays,
                decoration: const InputDecoration(labelText: 'Days after the job a customer can tip'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 1 || n > 60 ? 'Enter 1 to 60' : null;
                },
              ),
              const SizedBox(height: 24),
              Text('Work guarantee', style: Theme.of(context).textTheme.titleMedium),
              SwitchListTile(
                key: const Key('guarantee-enabled'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Customers can ask for a free fix'),
                subtitle: const Text('If a problem comes back after a job, the worker fixes it for free.'),
                value: _guarantee,
                onChanged: (v) => setState(() => _guarantee = v),
              ),
              TextFormField(
                key: const Key('guarantee-days'),
                controller: _guaranteeDays,
                decoration: const InputDecoration(labelText: 'Days after the job the guarantee lasts'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 1 || n > 90 ? 'Enter 1 to 90' : null;
                },
              ),
              const SizedBox(height: 24),
              Text('Skills test for new workers', style: Theme.of(context).textTheme.titleMedium),
              SwitchListTile(
                key: const Key('skills-enabled'),
                contentPadding: EdgeInsets.zero,
                title: const Text('New workers must pass a quiz before approval'),
                subtitle: const Text('Only for services that have questions (Admin → Skill questions).'),
                value: _skills,
                onChanged: (v) => setState(() => _skills = v),
              ),
              TextFormField(
                key: const Key('skills-questions'),
                controller: _skillQuestions,
                decoration: const InputDecoration(labelText: 'Questions in each test'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 3 || n > 20 ? 'Enter 3 to 20' : null;
                },
              ),
              TextFormField(
                key: const Key('skills-pass'),
                controller: _skillPass,
                decoration: const InputDecoration(labelText: 'Pass mark (% of answers right)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 40 || n > 100 ? 'Enter 40 to 100' : null;
                },
              ),
              TextFormField(
                key: const Key('skills-retry'),
                controller: _skillRetry,
                decoration: const InputDecoration(labelText: 'Hours to wait before trying again (0 = right away)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 0 || n > 168 ? 'Enter 0 to 168' : null;
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('save-settings'),
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save settings'),
              ),
              if (widget.settings.updatedAt != null) ...[
                const SizedBox(height: 12),
                Text('Last changed ${when(widget.settings.updatedAt)}', style: Theme.of(context).textTheme.bodySmall),
              ],
            ]),
            ),
          ),
        ]),
      );
}
