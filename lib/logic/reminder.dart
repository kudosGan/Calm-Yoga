import '../config.dart';
import '../models/yoga_class.dart';

String _stamp(DateTime time) {
  final t = time.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}${two(t.month)}${two(t.day)}T'
      '${two(t.hour)}${two(t.minute)}${two(t.second)}Z';
}

/// Opens Google Calendar with the class filled in. Their calendar then reminds
/// them. The join link is left out on purpose: a calendar entry would keep
/// showing it after access ends.
Uri googleCalendarLink(YogaClass yogaClass) =>
    Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': '${yogaClass.title} - $siteName',
      'dates':
          '${_stamp(yogaClass.start)}/'
          '${_stamp(yogaClass.start.add(classLength))}',
      'details': 'Open $siteName and go to My classes to join.',
    });

/// A ready-written invitation in the teacher's own email app.
Uri invitationEmail({required String name, required String email}) {
  final subject = 'Your invitation to $siteName';
  final body =
      'Hello $name,\n\nYou now have access to my yoga classes. Log in to '
      '$siteName, choose a class in the calendar and book it.\n\nSee you soon!';
  return Uri(
    scheme: 'mailto',
    path: email,
    query:
        'subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}',
  );
}
