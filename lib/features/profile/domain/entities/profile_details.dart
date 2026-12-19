class ProfileDetails {
  const ProfileDetails({
    this.fullName = '',
    this.contactNumber = '',
    this.email = '',
    this.userType = '',
    this.languageId = '',
    this.addressLine1 = '',
    this.addressLine2 = '',
    this.townCity = '',
    this.stateCountryRegion = '',
    this.postcodeZipcode = '',
    this.addressCountryId = '',
    this.photoPath = '',
    this.countrycode =''
  });
  final String countrycode;
  final String fullName;
  final String contactNumber;
  final String email;
  final String userType;
  final String languageId;
  final String addressLine1;
  final String addressLine2;
  final String townCity;
  final String stateCountryRegion;
  final String postcodeZipcode;
  final String addressCountryId;
  final String photoPath;
}
