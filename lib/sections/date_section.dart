// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../debug/rebuild_counter.dart';
import '../widgets/section_page.dart';

/// `GlassDatePicker`: the date, the time or both on gray capsules; a tap
/// opens UIKit's calendar (with month and year wheels) or its time wheels
/// on a platter of glass. Laid out as the kit's showcase's Plan tab: the
/// pickers in plain grouped lists (example/lib/showcase/plan.dart).
///
/// ```text
/// compact                          regular
/// Date Picker                      Date Picker
/// A TRIP                           A TRIP                REMINDER, RELEASE
/// [Depart       (Feb 12, 2027)]    [Depart  (Feb 12..)]  [Reminder (..)(..)]
/// [Return       (Feb 19, 2027)]    [Return  (Feb 19..)]  [Release  (Jan 15)]
/// [Flight            (07:40)]      [Flight     (07:40)]
/// REMINDER AND RELEASE             CHOSEN
/// [Reminder  (Dec 3, 2026)(..)]    [Trip      Feb 12, 2027 – Feb 19, 2027]
/// [Release      (Jan 15, 2027)]    [Flight                         07:40]
/// CHOSEN: Trip / Flight / Reminder / Release
/// ```
class DateSection extends StatefulWidget {
  const DateSection({super.key});

  @override
  State<DateSection> createState() => _DateSectionState();
}

class _DateSectionState extends State<DateSection> {
  DateTime _depart = DateTime(2027, 2, 12);
  DateTime _return = DateTime(2027, 2, 19);
  DateTime _flight = DateTime(2027, 2, 12, 7, 40);
  DateTime _when = DateTime.now();
  DateTime _release = DateTime(2027, 1, 15);

  static const List<String> _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  // As the kit's pickers write them on their capsules (its `_dateText` and
  // `_timeText`), so the summary reads as the pickers do.
  String _day(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';
  String _time(DateTime d) {
    final String mm = d.minute.toString().padLeft(2, '0');
    if (MediaQuery.alwaysUse24HourFormatOf(context)) {
      return '${d.hour.toString().padLeft(2, '0')}:$mm';
    }
    final int h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:$mm ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    RebuildCounter.record(DateSection);
    final DateTime today = DateTime.now();
    return SectionPage(
      title: 'Date Picker',
      slots: <SectionSlot>[
        // GlassDatePicker draws plain gray capsules at rest and mounts its
        // glass wheels/calendar in the root Overlay only while open, so the
        // closed rows carry no shader glass and move without scroll repaint.
        SectionSlot.pair(
          plain: true,
          (BuildContext context) => Block(
            caption: 'A trip',
            plain: true,
            child: Group(
              children: <Widget>[
                GroupRow(
                  label: 'Depart',
                  trailing: GlassDatePicker(
                    value: _depart,
                    onChanged: (DateTime d) => setState(() => _depart = d),
                  ),
                ),
                GroupRow(
                  label: 'Return',
                  trailing: GlassDatePicker(
                    value: _return,
                    firstDate: _depart,
                    onChanged: (DateTime d) => setState(() => _return = d),
                  ),
                ),
                GroupRow(
                  label: 'Flight',
                  trailing: GlassDatePicker(
                    value: _flight,
                    mode: GlassDatePickerMode.time,
                    onChanged: (DateTime d) => setState(() => _flight = d),
                  ),
                ),
              ],
            ),
          ),
          (BuildContext context) => Block(
            caption: 'Reminder and release',
            footer: 'Release takes a day from this year to two years on.',
            plain: true,
            child: Group(
              children: <Widget>[
                GroupRow(
                  label: 'Reminder',
                  trailing: GlassDatePicker(
                    value: _when,
                    mode: GlassDatePickerMode.dateAndTime,
                    onChanged: (DateTime d) => setState(() => _when = d),
                  ),
                ),
                GroupRow(
                  label: 'Release',
                  trailing: GlassDatePicker(
                    value: _release,
                    firstDate: DateTime(today.year),
                    lastDate: DateTime(today.year + 2, 12, 31),
                    onChanged: (DateTime d) => setState(() => _release = d),
                  ),
                ),
              ],
            ),
          ),
        ),
        SectionSlot.single(
          (BuildContext context) => Block(
            caption: 'Chosen',
            plain: true,
            child: Group(
              children: <Widget>[
                GroupRow(
                  label: 'Trip',
                  subtitle: '${_day(_depart)} \u2013 ${_day(_return)}',
                ),
                GroupRow(label: 'Flight', subtitle: _time(_flight)),
                GroupRow(
                  label: 'Reminder',
                  subtitle: '${_day(_when)}, ${_time(_when)}',
                ),
                GroupRow(label: 'Release', subtitle: _day(_release)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
