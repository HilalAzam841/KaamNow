import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/voice.dart';
import '../../core/api_exception.dart';
import '../../core/format.dart';
import '../../core/location.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import 'addresses_screen.dart';
import '../widgets/common.dart';
import '../widgets/voice_note.dart';
import '../widgets/language_button.dart';
import '../widgets/map_view.dart';
import '../../l10n/l10n.dart';

class NewRequestScreen extends StatefulWidget {
  const NewRequestScreen({super.key, this.categoryId, this.initialPin, this.workerId});
  final int? categoryId;

  /// Book again: the job goes only to this worker, at one of their free times.
  final int? workerId;

  /// Starts with the job location already set (e.g. from a map).
  final LatLng? initialPin;
  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _area = TextEditingController();
  final _budget = TextEditingController();
  List<ServiceCategory> _categories = [];
  int? _category;
  LatLng? _pin;
  DateTime _when = DateTime.now().add(const Duration(hours: 2));
  int _duration = 120;
  bool _emergency = false;
  List<TimeSlot>? _slots;
  PublicWorker? _worker;
  List<WorkerSlot>? _workerSlots;
  bool _slotsLoading = false;
  int _slotsCall = 0;
  final List<UploadFile> _images = [];
  VoiceClip? _voice;
  bool _busy = false;
  bool _locating = false;
  Map<String, String> _fieldErrors = {};
  List<SavedAddress> _saved = [];

  /// The customer's active business account, when they have one. [_forBusiness] books the job under it.
  Business? _business;
  bool _forBusiness = false;
  int? _businessPlaceId;

  /// The saved place the location fields came from; cleared when the customer changes them.
  int? _savedId;

  @override
  void initState() {
    super.initState();
    _category = widget.categoryId;
    _pin = widget.initialPin;
    final session = context.read<Session>();
    _address.text = session.user?.defaultAddress ?? '';
    session.api.savedAddresses().then((list) {
      if (!mounted) return;
      setState(() => _saved = list);
      final first = list.where((a) => a.isDefault).firstOrNull;
      if (widget.initialPin == null && _pin == null && first != null) _useSaved(first);
    }).catchError((_) {});
    session.api.myBusiness().then((b) {
      if (mounted && b != null && b.isActive) setState(() => _business = b);
    }).catchError((_) {});
    session.api.categories().then((c) {
      if (mounted) setState(() => _categories = c);
    }).catchError((_) {});
    if (widget.workerId != null) {
      session.api.worker(widget.workerId!).then((w) {
        if (!mounted) return;
        setState(() {
          _worker = w;
          final cats = {for (final s in w.activeServices) s.category};
          if (!cats.contains(_category)) _category = cats.length == 1 ? cats.first : null;
        });
        _loadSlots();
      }).catchError((Object e) {
        if (mounted) showError(context, e);
      });
    } else if (_category != null && _pin != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadSlots());
    }
  }

  static const durations = [60, 120, 180, 240, 360, 480];

  /// Loads the day's 2-hour slots and how many matching workers nearby are free in each.
  Future<void> _loadSlots() async {
    if (widget.workerId != null) return _loadWorkerSlots();
    if (_category == null || _pin == null || _emergency) {
      setState(() => _slots = null);
      return;
    }
    final call = ++_slotsCall;
    setState(() => _slotsLoading = true);
    try {
      final slots = await context.read<Session>().api.timeSlots(
          category: _category!, lat: _pin!.latitude, lng: _pin!.longitude, date: _when);
      if (mounted && call == _slotsCall) setState(() => _slots = slots);
    } catch (_) {
      if (mounted && call == _slotsCall) setState(() => _slots = null);
    } finally {
      if (mounted && call == _slotsCall) setState(() => _slotsLoading = false);
    }
  }

  Future<void> _loadWorkerSlots() async {
    if (_worker == null) return;
    final call = ++_slotsCall;
    setState(() => _slotsLoading = true);
    try {
      final slots = await context.read<Session>().api.workerSlots(_worker!.id, _when);
      if (mounted && call == _slotsCall) setState(() => _workerSlots = slots);
    } catch (_) {
      if (mounted && call == _slotsCall) setState(() => _workerSlots = null);
    } finally {
      if (mounted && call == _slotsCall) setState(() => _slotsLoading = false);
    }
  }

  Widget _workerSlotPicker(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final slots = _workerSlots;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(t.whenWorkerFree(_worker!.fullName.split(' ').first, day(_when)),
            style: theme.textTheme.titleSmall)),
        TextButton(key: const Key('slot-day'), onPressed: _pickDay, child: Text(t.otherDay)),
      ]),
      if (_slotsLoading && slots == null)
        const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator())
      else if (slots != null && slots.isEmpty)
        Text(t.noSlotsLeft, style: theme.textTheme.bodySmall)
      else if (slots != null) ...[
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in slots)
            ChoiceChip(
              key: Key('worker-slot-${s.start.hour}'),
              selected: _when == s.start,
              label: Text(clock(s.start)),
              onSelected: s.free ? (_) => setState(() => _when = s.start) : null,
            ),
        ]),
        if (!slots.any((s) => s.free))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(t.workerNotFreeThatDay, style: theme.textTheme.bodySmall),
          ),
      ],
    ]);
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context, firstDate: now, lastDate: now.add(const Duration(days: 30)), initialDate: _when);
    if (date == null || !mounted) return;
    setState(() => _when = DateTime(date.year, date.month, date.day, _when.hour, _when.minute));
    _loadSlots();
  }

  Widget _slotPicker(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(t.freeWorkersOn(day(_when)), style: theme.textTheme.titleSmall)),
        TextButton(key: const Key('slot-day'), onPressed: _pickDay, child: Text(t.otherDay)),
      ]),
      if (_slotsLoading && _slots == null)
        const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator())
      else if (_slots != null && _slots!.isEmpty)
        Text(t.noSlotsLeft, style: theme.textTheme.bodySmall)
      else if (_slots != null)
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in _slots!)
            ChoiceChip(
              key: Key('slot-${s.start.hour}'),
              selected: _when == s.start,
              label: Text('${clock(s.start)} · ${s.freeWorkers == 0 ? t.noneFree : t.nFree(s.freeWorkers)}'),
              onSelected: (_) => setState(() => _when = s.start),
            ),
        ]),
      if (_slots != null && _slots!.isNotEmpty && _slots!.every((s) => s.freeWorkers == 0))
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(t.allBusyHint, style: theme.textTheme.bodySmall),
        ),
    ]);
  }

  void _useBusinessPlace(BusinessAddressInfo a) {
    setState(() {
      _businessPlaceId = a.id;
      _savedId = null;
      _pin = LatLng(a.latitude, a.longitude);
      _address.text = a.address;
      _area.text = a.area;
    });
    _loadSlots();
  }

  Widget _businessSwitch(BuildContext context) {
    final t = context.t;
    final b = _business!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SwitchListTile(
        key: const Key('req-for-business'),
        contentPadding: EdgeInsets.zero,
        secondary: const Icon(Icons.business),
        title: Text(t.bookForBusiness(b.name)),
        subtitle: Text(t.bookForBusinessHint),
        value: _forBusiness,
        onChanged: (v) => setState(() {
          _forBusiness = v;
          if (!v) _businessPlaceId = null;
        }),
      ),
      if (_forBusiness && b.addresses.isNotEmpty)
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final a in b.addresses)
            ChoiceChip(
              key: Key('business-place-${a.id}'),
              avatar: const Icon(Icons.store, size: 18),
              label: Text(a.name),
              selected: _businessPlaceId == a.id,
              onSelected: (_) => _useBusinessPlace(a),
            ),
        ]),
    ]);
  }

  void _useSaved(SavedAddress a) {
    setState(() {
      _businessPlaceId = null;
      _savedId = a.id;
      _pin = LatLng(a.latitude, a.longitude);
      _address.text = a.address;
      _area.text = a.area;
    });
    _loadSlots();
  }

  Future<void> _saveThisPlace() async {
    final saved = await editAddress(context, pin: _pin, address: _address.text.trim(), area: _area.text.trim());
    if (saved == null || !mounted) return;
    setState(() {
      _saved = [..._saved.where((a) => a.id != saved.id), saved];
      _savedId = saved.id;
      _pin = LatLng(saved.latitude, saved.longitude);
      _address.text = saved.address;
      _area.text = saved.area;
    });
  }

  Widget _savedPlaces(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        for (final a in _saved)
          ChoiceChip(
            key: Key('saved-addr-${a.id}'),
            avatar: Icon(addressIcon(a.label), size: 18),
            label: Text(addressTitle(context, a)),
            selected: _savedId == a.id,
            onSelected: (_) => _useSaved(a),
          ),
        if (_pin != null && _savedId == null && _saved.length < maxSavedAddresses)
          ActionChip(
            key: const Key('save-this-place'),
            avatar: const Icon(Icons.bookmark_add_outlined, size: 18),
            label: Text(t.saveThisPlace),
            onPressed: _saveThisPlace,
          ),
      ]),
    );
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    final (fix, error) = await LocationService().current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (fix != null) {
        _pin = LatLng(fix.latitude, fix.longitude);
        _savedId = null;
        _businessPlaceId = null;
      }
    });
    if (fix != null) _loadSlots();
    if (error != null) showInfo(context, error);
  }

  Future<void> _pickImages() async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 80, maxWidth: 1600);
    for (final f in files.take(5 - _images.length)) {
      _images.add(UploadFile(field: 'images', filename: f.name, bytes: await f.readAsBytes()));
    }
    if (mounted) setState(() {});
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context, firstDate: now, lastDate: now.add(const Duration(days: 30)), initialDate: _when);
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (time == null) return;
    final dayChanged = !_sameDay(date, _when);
    setState(() => _when = DateTime(date.year, date.month, date.day, time.hour, time.minute));
    if (dayChanged) _loadSlots();
  }

  Future<void> _submit() async {
    setState(() => _fieldErrors = {});
    if (!_form.currentState!.validate()) return;
    if (_category == null) return showInfo(context, context.t.chooseService);
    if (_pin == null) return showInfo(context, context.t.setLocationFirst);
    if (_outsideCities) {
      return showInfo(context, context.t.notInAreaYet(
          context.read<Session>().config.cities.map((c) => c.name).join(', ')));
    }
    final city = _city;
    if (widget.workerId == null && city != null && !city.offers(_category!)) {
      return showInfo(context, context.t.serviceNotInCity(city.name));
    }
    setState(() => _busy = true);
    try {
      final api = context.read<Session>().api;
      final req = await api.createRequest(
            category: _category!,
            title: _title.text.trim(),
            description: _description.text.trim(),
            latitude: _pin!.latitude,
            longitude: _pin!.longitude,
            address: _address.text.trim(),
            area: _area.text.trim(),
            preferredTime: _when,
            durationMinutes: _duration,
            workerId: widget.workerId,
            budget: _budget.text.trim(),
            isEmergency: _emergency,
            forBusiness: _forBusiness && _business != null,
            images: _images,
          );
      // The voice note goes up after the job exists. If it fails the job is still posted.
      var voiceFailed = false;
      if (_voice != null) {
        try {
          await api.uploadVoiceNote(req.id, _voice!);
        } catch (_) {
          voiceFailed = true;
        }
      }
      if (!mounted) return;
      showInfo(context, voiceFailed ? context.t.voiceUploadFailed : switch (req.matchedWorkersCount) {
        null => context.t.jobPosted,
        0 => context.t.jobPostedNoWorkers,
        final n => context.t.jobPostedNotified(n),
      });
      context.pushReplacement('/requests/${req.id}');
    } on ApiException catch (e) {
      setState(() => _fieldErrors = e.fieldErrors);
      _form.currentState!.validate();
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// (category id, name) the customer can choose: the worker's services when booking one worker.
  /// A service the job's city does not offer stays in the list and gets a note under it.
  List<(int, String)> get _serviceChoices => _worker != null
      ? [for (final s in _worker!.activeServices) (s.category, s.categoryName)]
      : [for (final c in _categories) (c.id, c.name)];

  /// The city the pin is in (null before a pin, outside every city, or when no city is set up).
  City? get _city {
    final cities = context.read<Session>().config.cities;
    return _pin == null ? null : cityAt(cities, _pin!.latitude, _pin!.longitude);
  }

  /// True when the pin is somewhere KaamNow does not work yet.
  bool get _outsideCities => _pin != null && context.read<Session>().config.cities.isNotEmpty && _city == null;

  /// The city whose map the customer is looking at before placing a pin.
  City? _viewCity;

  Widget _cityStatus(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final cities = context.read<Session>().config.cities;
    if (_outsideCities) {
      return Card(
        key: const Key('outside-cities'),
        color: theme.colorScheme.errorContainer,
        child: ListTile(
          leading: const Icon(Icons.location_off),
          title: Text(t.notInAreaYet(cities.map((c) => c.name).join(', '))),
        ),
      );
    }
    final city = _city;
    if (city == null || cities.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(t.jobInCity(city.name), key: const Key('job-city'), style: theme.textTheme.bodySmall),
    );
  }

  Widget _cityChips(BuildContext context) {
    final cities = context.read<Session>().config.cities;
    if (cities.length < 2 || _pin != null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(spacing: 8, runSpacing: 4, children: [
        for (final c in cities)
          ChoiceChip(
            key: Key('city-${c.id}'),
            avatar: const Icon(Icons.location_city, size: 18),
            label: Text(c.name),
            selected: (_viewCity ?? cities.first).id == c.id,
            onSelected: (_) => setState(() => _viewCity = c),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<Session>().config;
    final view = _viewCity ?? (config.cities.isEmpty ? null : config.cities.first);
    final center = _pin ?? (view == null ? LatLng(config.cityLat, config.cityLng) : LatLng(view.latitude, view.longitude));
    final city = _city;
    final emergencyFee = city?.emergencyFee ?? config.emergencyFee;
    final categoryHidden = _worker == null && _category != null && city != null && !city.offers(_category!);
    return Scaffold(
      appBar: AppBar(title: Text(context.t.postAJob), actions: const [LanguageButton()]),
      body: PageBody(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (widget.workerId != null)
              Card(
                key: const Key('booking-worker-banner'),
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.favorite),
                  title: Text(_worker == null ? '…' : context.t.bookingWorkerDirectly(_worker!.fullName)),
                  subtitle: Text(context.t.bookingWorkerDirectlyHint),
                ),
              ),
            DropdownButtonFormField<int>(
              key: _worker == null ? const Key('req-category') : Key('req-category-${_worker!.id}'),
              initialValue: _serviceChoices.any((c) => c.$1 == _category) ? _category : null,
              decoration: InputDecoration(labelText: context.t.service),
              items: [for (final c in _serviceChoices) DropdownMenuItem(value: c.$1, child: Text(c.$2))],
              onChanged: (v) {
                setState(() => _category = v);
                _loadSlots();
              },
              validator: (v) => v == null ? context.t.chooseAService : _fieldErrors['category'],
            ),
            if (categoryHidden)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(context.t.serviceNotInCity(city.name), key: const Key('service-not-in-city'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('req-title'),
              controller: _title,
              decoration: InputDecoration(labelText: context.t.titleLabel, hintText: context.t.titleHint),
              validator: (v) => (v ?? '').trim().length < 5 ? 'At least 5 characters' : _fieldErrors['title'],
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('req-description'),
              controller: _description,
              maxLines: 4,
              decoration: InputDecoration(labelText: context.t.describeProblem, alignLabelWithHint: true),
              validator: (v) =>
                  (v ?? '').trim().length < 10 ? 'Add a little more detail (10+ characters)' : _fieldErrors['description'],
            ),
            const SizedBox(height: 8),
            VoiceNoteRecorder(onChanged: (clip) => _voice = clip),
            SectionTitle(context.t.location),
            if (_business != null) _businessSwitch(context),
            _savedPlaces(context),
            _cityChips(context),
            KaamMap(
              center: center,
              zoom: _pin == null ? 12 : 15,
              key: ValueKey(_pin ?? view?.id),
              pins: [if (_pin != null) MapPin(_pin!, icon: Icons.location_pin, color: Colors.red, label: context.t.jobLocation)],
              onTap: (p) {
                setState(() {
                  _pin = p;
                  _savedId = null;
                  _businessPlaceId = null;
                });
                _loadSlots();
              },
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: Text(_pin == null ? context.t.tapMapToPin : context.t.pinPlaced,
                    style: Theme.of(context).textTheme.bodySmall),
              ),
              TextButton.icon(
                onPressed: _locating ? null : _useMyLocation,
                icon: _locating
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location),
                label: Text(context.t.useMyLocation),
              ),
            ]),
            _cityStatus(context),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('req-address'),
              controller: _address,
              onChanged: (_) {
                if (_savedId != null || _businessPlaceId != null) {
                  setState(() {
                    _savedId = null;
                    _businessPlaceId = null;
                  });
                }
              },
              decoration: InputDecoration(labelText: context.t.address, helperText: context.t.addressHelper),
              validator: (v) => (v ?? '').trim().length < 5 ? context.t.enterAddress : _fieldErrors['address'],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _area,
              decoration: InputDecoration(labelText: context.t.areaOptional, hintText: context.t.areaHint),
            ),
            SectionTitle(context.t.details),
            if (_worker != null) _workerSlotPicker(context),
            if (widget.workerId == null && !_emergency && _slots != null) _slotPicker(context),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: Text(context.t.preferredTime),
              subtitle: Text(_emergency ? when(_when) : whenWindow(_when, _duration)),
              trailing: TextButton(
                  key: const Key('req-pick-time'), onPressed: _pickTime, child: Text(context.t.change)),
            ),
            if (!_emergency)
              DropdownButtonFormField<int>(
                key: const Key('req-duration'),
                isExpanded: true,
                initialValue: _duration,
                decoration: InputDecoration(labelText: context.t.howLongJob, helperText: context.t.howLongJobHelp),
                items: [for (final d in durations) DropdownMenuItem(value: d, child: Text(durationLabel(d)))],
                onChanged: (v) => setState(() => _duration = v ?? 120),
              ),
            if (_fieldErrors['preferred_time'] != null)
              Text(_fieldErrors['preferred_time']!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            TextFormField(
              controller: _budget,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.t.budgetOptional, prefixText: context.t.rsPrefix),
              validator: (v) {
                if ((v ?? '').trim().isEmpty) return _fieldErrors['budget'];
                return double.tryParse(v!.trim()) == null ? context.t.enterNumber : _fieldErrors['budget'];
              },
            ),
            if (config.emergencyEnabled && widget.workerId == null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _emergency,
                onChanged: (v) {
                  setState(() => _emergency = v);
                  _loadSlots();
                },
                title: Text(context.t.emergency),
                subtitle: Text(isZeroMoney(emergencyFee)
                    ? context.t.emergencyNoFee
                    : context.t.emergencySubtitle(rs(emergencyFee))),
              ),
            SectionTitle(context.t.photosOptional),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < _images.length; i++)
                Stack(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(_images[i].bytes, width: 84, height: 84, fit: BoxFit.cover),
                  ),
                  PositionedDirectional(
                    end: 0,
                    top: 0,
                    child: IconButton.filledTonal(
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _images.removeAt(i)),
                    ),
                  ),
                ]),
              if (_images.length < 5)
                OutlinedButton.icon(onPressed: _pickImages, icon: const Icon(Icons.add_a_photo), label: Text(context.t.add)),
            ]),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('req-submit'),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(context.t.postJobGetOffers),
            ),
            const SizedBox(height: 32),
          ]),
        ),
      ),
    );
  }
}
