import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jaidem/core/data/injection.dart';
import 'package:jaidem/core/localization/app_localizations.dart';
import 'package:jaidem/core/utils/constants/app_constants.dart';
import 'package:jaidem/core/utils/style/app_colors.dart';
import 'package:jaidem/features/booking/data/hall_booking_service.dart';
import 'package:jaidem/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HallBookingPage extends StatefulWidget {
  final HallBookingService? service;
  const HallBookingPage({super.key, this.service});
  @override
  State<HallBookingPage> createState() => _HallBookingPageState();
}

class _HallBookingPageState extends State<HallBookingPage> {
  late final HallBookingService _service;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController();
  final _group = TextEditingController(), _purpose = TextEditingController();
  List<BookingHall> _halls = [];
  List<BookingSlot> _slots = [];
  BookingHall? _hall;
  late DateTime _date;
  int? _start, _end;
  bool _loading = true,
      _loadingSlots = false,
      _sending = false,
      _slotsFailed = false;
  String? _error;
  String? _lastSubmissionId, _lastSubmissionFingerprint;
  int _loadSequence = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? HallBookingService();
    final now = bookingNow();
    _date = DateTime(now.year, now.month, now.day);
    final prefs = sl<SharedPreferences>();
    final user = context.read<ProfileCubit>().currentUser;
    _name.text =
        user?.fullname ?? prefs.getString(AppConstants.userFullname) ?? '';
    _email.text = [
      user?.email,
      user?.login,
      prefs.getString(AppConstants.userLogin)
    ]
        .whereType<String>()
        .firstWhere((value) => value.contains('@'), orElse: () => '');
    _loadHalls();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _group.dispose();
    _purpose.dispose();
    super.dispose();
  }

  Future<void> _loadHalls() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final halls = await _service.halls();
      if (!mounted) return;
      setState(() {
        _halls = halls;
        _hall = halls.firstOrNull;
        _loading = false;
      });
      if (_hall != null) await _loadSlots();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'booking_load_error';
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadSlots() async {
    final hall = _hall;
    if (hall == null) return;
    final sequence = ++_loadSequence;
    setState(() {
      _loadingSlots = true;
      _slotsFailed = false;
      _start = null;
      _end = null;
      _slots = [];
    });
    try {
      final slots = await _service.slots(hall.id, _date);
      if (mounted && sequence == _loadSequence) {
        setState(() {
          _slots = slots;
          _loadingSlots = false;
        });
      }
    } catch (_) {
      if (mounted && sequence == _loadSequence) {
        setState(() {
          _slotsFailed = true;
          _loadingSlots = false;
        });
      }
    }
  }

  Future<void> _send() async {
    if (_sending ||
        _loadingSlots ||
        _slotsFailed ||
        _hall == null ||
        !(_form.currentState?.validate() ?? false)) {
      return;
    }
    final start = _start, end = _end;
    if (start == null ||
        end == null ||
        !bookingTimeAvailable(_date, start, end, _slots)) {
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final fingerprint = jsonEncode([
      _hall!.id,
      bookingDateKey(_date),
      start,
      end,
      _name.text.trim(),
      _email.text.trim().toLowerCase(),
      _purpose.text.trim(),
      _group.text.trim()
    ]);
    if (_lastSubmissionFingerprint != fingerprint ||
        _lastSubmissionId == null) {
      _lastSubmissionId = bookingRequestId();
      _lastSubmissionFingerprint = fingerprint;
    }
    try {
      await _service.submit(
          requestId: _lastSubmissionId!,
          hall: _hall!,
          date: _date,
          start: start,
          end: end,
          name: _name.text,
          email: _email.text,
          purpose: _purpose.text,
          group: _group.text);
      if (!mounted) return;
      await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
                title: Text(context.tr('booking_sent')),
                content: Text(context.tr('booking_sent_message')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(context.tr('ok')))
                ],
              ));
      if (mounted) {
        _lastSubmissionId = null;
        _lastSubmissionFingerprint = null;
        _purpose.clear();
        await _loadSlots();
      }
    } on BookingConflict {
      if (mounted) {
        await _loadSlots();
        if (mounted) setState(() => _error = 'booking_conflict');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'booking_send_error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final starts = [
      for (int m = 540; m <= 1410; m += 30)
        if (bookingTimeAvailable(_date, m, m + 30, _slots)) m
    ];
    final start = starts.contains(_start) ? _start : null;
    final ends = [
      if (start != null)
        for (int m = start + 30; m <= 1440; m += 30)
          if (bookingTimeAvailable(_date, start, m, _slots)) m
    ];
    final end = ends.contains(_end) ? _end : null;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hall_booking'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _halls.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(context.tr(_error ?? 'booking_no_halls')),
                  TextButton(
                      onPressed: _loadHalls, child: Text(context.tr('retry'))),
                ]))
              : AbsorbPointer(
                  absorbing: _sending,
                  child: Form(
                    key: _form,
                    child:
                        ListView(padding: const EdgeInsets.all(20), children: [
                      Text(context.tr('booking_intro'),
                          style: const TextStyle(height: 1.5)),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                          initialValue: _hall?.id,
                          decoration: InputDecoration(
                              labelText: context.tr('booking_hall'),
                              border: const OutlineInputBorder()),
                          items: _halls
                              .map((h) => DropdownMenuItem(
                                  value: h.id, child: Text(h.name)))
                              .toList(),
                          onChanged: (id) {
                            setState(() =>
                                _hall = _halls.firstWhere((h) => h.id == id));
                            _loadSlots();
                          }),
                      if (_hall?.address.isNotEmpty ?? false)
                        Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(_hall!.address)),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_month),
                          label: Text(
                              '${context.tr('booking_date')}: ${_date.day.toString().padLeft(2, '0')}.${_date.month.toString().padLeft(2, '0')}.${_date.year}'),
                          onPressed: () async {
                            final now = bookingNow();
                            final today =
                                DateTime(now.year, now.month, now.day);
                            final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    _date.isBefore(today) ? today : _date,
                                firstDate: today,
                                lastDate: today.add(const Duration(days: 365)));
                            if (date != null && mounted) {
                              setState(() => _date = date);
                              _loadSlots();
                            }
                          }),
                      const SizedBox(height: 12),
                      if (_loadingSlots)
                        const LinearProgressIndicator()
                      else if (_slotsFailed) ...[
                        Text(context.tr('booking_load_error')),
                        TextButton(
                            onPressed: _loadSlots,
                            child: Text(context.tr('retry'))),
                      ] else ...[
                        Text(context.tr('booking_occupied'),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        if (_slots.isEmpty)
                          Text(context.tr('booking_day_free'))
                        else
                          Wrap(
                              spacing: 8,
                              children: _slots
                                  .map((s) => Chip(
                                      label: Text(
                                          '${bookingTime(s.start)}–${bookingTime(s.end)}')))
                                  .toList()),
                        const SizedBox(height: 16),
                        if (starts.isEmpty)
                          Text(context.tr('booking_no_times'))
                        else
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child: DropdownButtonFormField<int>(
                                        key: ValueKey(
                                            'start-${_hall?.id}-${bookingDateKey(_date)}-$start'),
                                        initialValue: start,
                                        decoration: InputDecoration(
                                            labelText:
                                                context.tr('booking_start'),
                                            border: const OutlineInputBorder()),
                                        items: starts
                                            .map((m) => DropdownMenuItem(
                                                value: m,
                                                child: Text(bookingTime(m))))
                                            .toList(),
                                        validator: (v) => v == null
                                            ? context.tr('booking_choose_time')
                                            : null,
                                        onChanged: (value) => setState(() {
                                              _start = value;
                                              _end = value == null
                                                  ? null
                                                  : value + 30;
                                            }))),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: DropdownButtonFormField<int>(
                                        key: ValueKey(
                                            'end-${_hall?.id}-${bookingDateKey(_date)}-$start-$end'),
                                        initialValue: end,
                                        decoration: InputDecoration(
                                            labelText:
                                                context.tr('booking_end'),
                                            border: const OutlineInputBorder()),
                                        items: ends
                                            .map((m) => DropdownMenuItem(
                                                value: m,
                                                child: Text(bookingTime(m))))
                                            .toList(),
                                        validator: (v) => v == null
                                            ? context.tr('booking_choose_time')
                                            : null,
                                        onChanged: start == null
                                            ? null
                                            : (value) =>
                                                setState(() => _end = value))),
                              ]),
                      ],
                      const SizedBox(height: 24),
                      _text(_name, 'booking_name',
                          max: 80,
                          validator: (v) => v.trim().length < 2
                              ? context.tr('booking_name_required')
                              : null),
                      const SizedBox(height: 16),
                      _text(_email, 'email',
                          max: 254,
                          keyboard: TextInputType.emailAddress,
                          validator: (v) =>
                              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                      .hasMatch(v.trim())
                                  ? context.tr('booking_email_required')
                                  : null),
                      const SizedBox(height: 16),
                      _text(_group, 'booking_group',
                          max: 20,
                          validator: (v) => v.trim().isNotEmpty &&
                                  !RegExp(r'^\d+\.\d+$').hasMatch(v.trim())
                              ? context.tr('booking_group_invalid')
                              : null),
                      const SizedBox(height: 16),
                      _text(_purpose, 'booking_purpose',
                          max: 300,
                          lines: 3,
                          validator: (v) => v.trim().isEmpty
                              ? context.tr('booking_purpose_required')
                              : null),
                      if (_error != null)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(context.tr(_error!),
                                style: const TextStyle(color: Colors.red))),
                      const SizedBox(height: 20),
                      FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              minimumSize: const Size.fromHeight(50)),
                          onPressed: _sending ||
                                  _loadingSlots ||
                                  _slotsFailed ||
                                  start == null ||
                                  end == null
                              ? null
                              : _send,
                          child: _sending
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : Text(context.tr('booking_submit'))),
                      const SizedBox(height: 12),
                      Text(context.tr('booking_approval_note'),
                          style: TextStyle(
                              color: Colors.grey.shade600, height: 1.4)),
                      const SizedBox(height: 20),
                    ]),
                  )),
    );
  }

  Widget _text(TextEditingController controller, String key,
          {required int max,
          int lines = 1,
          TextInputType? keyboard,
          required String? Function(String) validator}) =>
      TextFormField(
        controller: controller,
        maxLength: max,
        maxLines: lines,
        keyboardType: keyboard ??
            (lines > 1 ? TextInputType.multiline : TextInputType.text),
        decoration: InputDecoration(
            labelText: context.tr(key),
            border: const OutlineInputBorder(),
            counterText: ''),
        validator: (value) => validator(value ?? ''),
      );
}
