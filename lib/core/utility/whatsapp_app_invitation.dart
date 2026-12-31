const _playStoreLink =
    'https://play.google.com/store/apps/details?id=com.lbm.dropline';
const _appStoreLink = 'https://apps.apple.com/us/app/dropline-site/id6836188970';

Uri whatsappAppInvitationUri(String mobile) {
  const message = '''
Hi!

Please use the links below to download the app and join the project.

Play Store: $_playStoreLink

App Store: $_appStoreLink
''';
  return Uri.https('wa.me', '/91$mobile', {'text': message});
}
