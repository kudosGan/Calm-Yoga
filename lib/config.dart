/// Words and settings you are likely to change. Edit them here only.
library;

const siteName = 'Calm Yoga';

/// Where the website lives, for the QR code. Leave empty to use the address
/// the site is opened from.
const appAddress = '';

const teacherName = 'your teacher';

const teacherPhilosophy =
    "One must elevate, and not degrade, oneself by one's own mind. The mind "
    "alone is one's friend as well as one's enemy.";
const teacherPhilosophySource = 'Bhagavad Gita 6.5';

const welcomeTitle = 'Breathe, stretch and feel at home';

const welcomeText =
    'Gentle online yoga classes with $teacherName, for every body and every '
    'level. Enroll, pick a class from the calendar and join from home.';

/// Show two marked examples while no class is scheduled. Set to false once the
/// real schedule is running.
const showSampleClasses = true;

/// The online meeting tool. It is only a label: each class has its own plain
/// join link, so you can change tools without changing any code.
const meetingToolName = 'Ekam';

/// A class stays on the student's page, with its link, for this long.
const classLength = Duration(minutes: 90);

/// Free taste for people without access: how long, and how early they may join.
const trialLength = Duration(minutes: 15);
const trialEarlyEntry = Duration(minutes: 10);

/// Practice version only: logging in with this email opens the teacher pages.
/// With the real server, the teacher is whoever is listed in "teachers" there.
const demoTeacherEmail = 'teacher@example.com';
