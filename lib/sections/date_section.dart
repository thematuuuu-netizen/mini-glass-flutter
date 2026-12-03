// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:liquidum/liquidum.dart';

import '../widgets/art.dart';
import '../widgets/section_page.dart';

/// Part 8 — `GlassDatePicker`: the date, the time or both on gray
/// capsules; a tap opens UIKit's calendar (with month and year wheels) or
/// its time wheels on a platter of glass. Usage as in the kit's README,
/// its showcase's Plan tab and its playground.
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

  String _day(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';
  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final DateTime today = DateTime.now();
    return SectionPage(
      title: 'Date Picker',
      children: <Widget>[
        Columns(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Caption('Date, and time · a trip'),
                Stage(
                  photo: 'aurora',
                  height: 230,
                  alignment: Alignment.topCenter,
                  child: Panel(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _Row(
                          label: 'Depart',
                          child: GlassDatePicker(
                            value: _depart,
                            onChanged: (DateTime d) =>
                                setState(() => _depart = d),
                          ),
                        ),
                        _Row(
                          label: 'Return',
                          child: GlassDatePicker(
                            value: _return,
                            firstDate: _depart,
                            onChanged: (DateTime d) =>
                                setState(() => _return = d),
                          ),
                        ),
                        _Row(
                          label: 'Flight',
                          child: GlassDatePicker(
                            value: _flight,
                            mode: GlassDatePickerMode.time,
                            onChanged: (DateTime d) =>
                                setState(() => _flight = d),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Caption('Date and time · GlassDatePickerMode.dateAndTime'),
                Stage(
                  photo: 'milky_way',
                  height: 230,
                  alignment: Alignment.topCenter,
                  child: Panel(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _Row(
                          label: 'Reminder',
                          child: GlassDatePicker(
                            value: _when,
                            mode: GlassDatePickerMode.dateAndTime,
                            onChanged: (DateTime d) =>
                                setState(() => _when = d),
                          ),
                        ),
                        _Row(
                          label: 'Release (this year on)',
                          child: GlassDatePicker(
                            value: _release,
                            firstDate: DateTime(today.year),
                            lastDate: DateTime(today.year + 2, 12, 31),
                            onChanged: (DateTime d) =>
                                setState(() => _release = d),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const Caption('Chosen'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            Glass(
              child: Pill(
                '${_day(_depart)} \u2013 ${_day(_return)}',
                icon: CupertinoIcons.calendar,
              ),
            ),
            Glass(
              child: Pill(
                'Flight ${_time(_flight)}',
                icon: CupertinoIcons.airplane,
              ),
            ),
            Glass(
              child: Pill(
                '${_day(_when)} ${_time(_when)}',
                icon: CupertinoIcons.bell_fill,
              ),
            ),
            Glass(
              child: Pill(_day(_release), icon: CupertinoIcons.music_note_2),
            ),
          ],
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 17,
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
