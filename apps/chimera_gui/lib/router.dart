import 'dart:async';

import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'alphabet_decode_page.dart';
import 'alphabet_encode_page.dart';
import 'base64_decode_page.dart';
import 'base64_encode_page.dart';
import 'card_page.dart';
import 'certificate_convert_page.dart';
import 'certificate_inspect_page.dart';
import 'checksum_generate_page.dart';
import 'cipher_decode_page.dart';
import 'cipher_encode_page.dart';
import 'cron_page.dart';
import 'date_page.dart';
import 'dotnet_build_page.dart';
import 'dotnet_bump_page.dart';
import 'dotnet_clean_page.dart';
import 'dotnet_library_page.dart';
import 'dotnet_project_page.dart';
import 'dotnet_tag_page.dart';
import 'dotnet_test_page.dart';
import 'gzip_compress_page.dart';
import 'gzip_decompress_page.dart';
import 'hash_generate_page.dart';
import 'home_frame.dart';
import 'html_decode_page.dart';
import 'html_encode_page.dart';
import 'identity_document_page.dart';
import 'json_csv_page.dart';
import 'json_format_page.dart';
import 'json_table_page.dart';
import 'json_yaml_page.dart';
import 'jwt_create_page.dart';
import 'jwt_inspect_page.dart';
import 'language_preferences.dart';
import 'list_compare_page.dart';
import 'look.dart';
import 'lorem_page.dart';
import 'minimal_library_page.dart';
import 'number_base_page.dart';
import 'password_page.dart';
import 'person_page.dart';
import 'project_template_page.dart';
import 'qr_decode_page.dart';
import 'qr_encode_page.dart';
import 'result_panel.dart';
import 'sql_format_page.dart';
import 'text_analyze_page.dart';
import 'text_compare_page.dart';
import 'text_escape_page.dart';
import 'text_transform_page.dart';
import 'text_unescape_page.dart';
import 'theme_preferences.dart';
import 'type_periodic_page.dart';
import 'update_page.dart';
import 'url_decode_page.dart';
import 'url_encode_page.dart';
import 'uuid_page.dart';
import 'xml_format_page.dart';

GoRouter buildRouter({
  required LoremOperationService loremService,
  required LoremClipboardWriter loremClipboardWriter,
  required LoremFileSaver loremFileSaver,
  required LoremOutputEncoder loremOutputEncoder,
  required PasswordOperationService passwordService,
  required PasswordClipboardWriter passwordClipboardWriter,
  required PasswordFileSaver passwordFileSaver,
  required PasswordOutputEncoder passwordOutputEncoder,
  required UuidOperationService uuidService,
  required UuidClipboardWriter uuidClipboardWriter,
  required UuidFileSaver uuidFileSaver,
  required UuidOutputEncoder uuidOutputEncoder,
  required CardOperationService cardService,
  required CardClipboardWriter cardClipboardWriter,
  required CardFileSaver cardFileSaver,
  required CardOutputEncoder cardOutputEncoder,
  required IdentityDocumentOperationService identityDocumentService,
  required IdentityDocumentClipboardWriter identityDocumentClipboardWriter,
  required IdentityDocumentFileSaver identityDocumentFileSaver,
  required IdentityDocumentOutputEncoder identityDocumentOutputEncoder,
  required PersonOperationService personService,
  required PersonClipboardWriter personClipboardWriter,
  required PersonFileSaver personFileSaver,
  required PersonOutputEncoder personOutputEncoder,
  required JwtCreateOperationService jwtCreateService,
  required JwtCreateFilePicker jwtCreateFilePicker,
  required JwtCreateClipboardReader jwtCreateClipboardReader,
  required JwtCreateClipboardWriter jwtCreateClipboardWriter,
  required JwtCreateFileSaver jwtCreateFileSaver,
  required JwtInspectOperationService jwtInspectService,
  required JwtInspectFilePicker jwtInspectFilePicker,
  required JwtInspectClipboardReader jwtInspectClipboardReader,
  required JwtInspectClipboardWriter jwtInspectClipboardWriter,
  required QrDecodeOperationService qrDecodeService,
  required QrDecodeFilePicker qrDecodeFilePicker,
  required QrDecodeClipboardWriter qrDecodeClipboardWriter,
  required QrDecodeFileSaver qrDecodeFileSaver,
  required QrEncodeOperationService qrEncodeService,
  required QrEncodeFilePicker qrEncodeFilePicker,
  required QrEncodeClipboardReader qrEncodeClipboardReader,
  required QrEncodeFileSaver qrEncodeFileSaver,
  required UrlDecodeOperationService urlDecodeService,
  required UrlDecodeFilePicker urlDecodeFilePicker,
  required UrlDecodeClipboardReader urlDecodeClipboardReader,
  required UrlDecodeClipboardWriter urlDecodeClipboardWriter,
  required UrlDecodeFileSaver urlDecodeFileSaver,
  required UrlDecodeOutputEncoder urlDecodeOutputEncoder,
  required HtmlDecodeOperationService htmlDecodeService,
  required HtmlDecodeFilePicker htmlDecodeFilePicker,
  required HtmlDecodeClipboardReader htmlDecodeClipboardReader,
  required HtmlDecodeClipboardWriter htmlDecodeClipboardWriter,
  required HtmlDecodeFileSaver htmlDecodeFileSaver,
  required HtmlDecodeOutputEncoder htmlDecodeOutputEncoder,
  required ChecksumGenerateOperationService checksumGenerateService,
  required ChecksumGenerateFilePicker checksumGenerateFilePicker,
  required ChecksumGenerateClipboardReader checksumGenerateClipboardReader,
  required ChecksumGenerateClipboardWriter checksumGenerateClipboardWriter,
  required ChecksumGenerateFileSaver checksumGenerateFileSaver,
  required ChecksumGenerateOutputEncoder checksumGenerateOutputEncoder,
  required HashGenerateOperationService hashGenerateService,
  required HashGenerateFilePicker hashGenerateFilePicker,
  required HashGenerateClipboardReader hashGenerateClipboardReader,
  required HashGenerateClipboardWriter hashGenerateClipboardWriter,
  required HashGenerateFileSaver hashGenerateFileSaver,
  required HashGenerateOutputEncoder hashGenerateOutputEncoder,
  required HtmlEncodeOperationService htmlEncodeService,
  required HtmlEncodeFilePicker htmlEncodeFilePicker,
  required HtmlEncodeClipboardReader htmlEncodeClipboardReader,
  required HtmlEncodeClipboardWriter htmlEncodeClipboardWriter,
  required HtmlEncodeFileSaver htmlEncodeFileSaver,
  required HtmlEncodeOutputEncoder htmlEncodeOutputEncoder,
  required UrlEncodeOperationService urlEncodeService,
  required UrlEncodeFilePicker urlEncodeFilePicker,
  required UrlEncodeClipboardReader urlEncodeClipboardReader,
  required UrlEncodeClipboardWriter urlEncodeClipboardWriter,
  required UrlEncodeFileSaver urlEncodeFileSaver,
  required UrlEncodeOutputEncoder urlEncodeOutputEncoder,
  required CipherEncodeOperationService cipherEncodeService,
  required CipherEncodeFilePicker cipherEncodeFilePicker,
  required CipherEncodeClipboardReader cipherEncodeClipboardReader,
  required CipherEncodeClipboardWriter cipherEncodeClipboardWriter,
  required CipherEncodeFileSaver cipherEncodeFileSaver,
  required CipherEncodeOutputEncoder cipherEncodeOutputEncoder,
  required AlphabetEncodeOperationService alphabetEncodeService,
  required AlphabetEncodeFilePicker alphabetEncodeFilePicker,
  required AlphabetEncodeClipboardReader alphabetEncodeClipboardReader,
  required AlphabetEncodeClipboardWriter alphabetEncodeClipboardWriter,
  required AlphabetEncodeFileSaver alphabetEncodeFileSaver,
  required AlphabetEncodeOutputEncoder alphabetEncodeOutputEncoder,
  required AlphabetDecodeOperationService alphabetDecodeService,
  required AlphabetDecodeFilePicker alphabetDecodeFilePicker,
  required AlphabetDecodeClipboardReader alphabetDecodeClipboardReader,
  required AlphabetDecodeClipboardWriter alphabetDecodeClipboardWriter,
  required AlphabetDecodeFileSaver alphabetDecodeFileSaver,
  required AlphabetDecodeOutputEncoder alphabetDecodeOutputEncoder,
  required CipherDecodeOperationService cipherDecodeService,
  required CipherDecodeFilePicker cipherDecodeFilePicker,
  required CipherDecodeClipboardReader cipherDecodeClipboardReader,
  required CipherDecodeClipboardWriter cipherDecodeClipboardWriter,
  required CipherDecodeFileSaver cipherDecodeFileSaver,
  required CipherDecodeOutputEncoder cipherDecodeOutputEncoder,
  required GzipCompressOperationService gzipCompressService,
  required GzipCompressFilePicker gzipCompressFilePicker,
  required GzipCompressClipboardReader gzipCompressClipboardReader,
  required GzipCompressFileSaver gzipCompressFileSaver,
  required GzipDecompressOperationService gzipDecompressService,
  required GzipDecompressFilePicker gzipDecompressFilePicker,
  required GzipDecompressClipboardWriter gzipDecompressClipboardWriter,
  required GzipDecompressFileSaver gzipDecompressFileSaver,
  required CertificateConvertOperationService certificateConvertService,
  required CertificateConvertFilePicker certificateConvertFilePicker,
  required CertificateConvertFileSaver certificateConvertFileSaver,
  required CertificateConvertClipboardReader certificateConvertClipboardReader,
  required CertificateConvertClipboardWriter certificateConvertClipboardWriter,
  required CertificateInspectOperationService certificateInspectService,
  required CertificateInspectFilePicker certificateInspectFilePicker,
  required CertificateInspectClipboardReader certificateInspectClipboardReader,
  required CertificateInspectClipboardWriter certificateInspectClipboardWriter,
  required bool updateChecksEnabled,
  required UpdateCheckCallback? updateChecker,
  required UpdateApplyCallback? updateApplier,
  required MessageCatalog catalog,
  required LanguagePreferenceController languageController,
  required ThemePreferenceController themeController,
  required Base64DecodeService base64DecodeService,
  required Base64EncodeService base64EncodeService,
  required CronService cronService,
  required DateService dateService,
  required JsonCsvService jsonCsvService,
  required JsonFormatService jsonFormatService,
  required JsonTableService jsonTableService,
  required JsonYamlService jsonYamlService,
  required ListCompareService listCompareService,
  required NumberBaseService numberBaseService,
  required TextAnalyzeService textAnalyzeService,
  required TextCompareService textCompareService,
  required TextEscapeService textEscapeService,
  required TextTransformService textTransformService,
  required TextUnescapeService textUnescapeService,
  required SqlFormatService sqlFormatService,
  required XmlFormatService xmlFormatService,
  required DateTime Function() currentTime,
  required Base64DecodeFilePicker base64DecodeFilePicker,
  required Base64DecodeFileSaver base64DecodeFileSaver,
  required Base64DecodeClipboardReader base64DecodeClipboardReader,
  required Base64DecodeClipboardWriter base64DecodeClipboardWriter,
  required Base64DecodePreviewDecoder base64DecodePreviewDecoder,
  required Base64EncodeFilePicker base64EncodeFilePicker,
  required Base64EncodeFileSaver base64EncodeFileSaver,
  required Base64EncodeClipboardReader base64EncodeClipboardReader,
  required Base64EncodeClipboardWriter base64EncodeClipboardWriter,
  required Base64EncodeOutputEncoder base64EncodeOutputEncoder,
  required CronFilePicker cronFilePicker,
  required DateFilePicker dateFilePicker,
  required JsonCsvFilePicker jsonCsvFilePicker,
  required JsonCsvFileSaver jsonCsvFileSaver,
  required JsonFormatFilePicker jsonFormatFilePicker,
  required JsonFormatFileSaver jsonFormatFileSaver,
  required JsonFormatClipboardReader jsonFormatClipboardReader,
  required JsonFormatClipboardWriter jsonFormatClipboardWriter,
  required JsonTableFilePicker jsonTableFilePicker,
  required JsonYamlFilePicker jsonYamlFilePicker,
  required JsonYamlFileSaver jsonYamlFileSaver,
  required ListCompareFilePicker listCompareLeftFilePicker,
  required ListCompareFilePicker listCompareRightFilePicker,
  required ListCompareFileSaver listCompareFileSaver,
  required ListCompareClipboardReader listCompareLeftClipboardReader,
  required ListCompareClipboardReader listCompareRightClipboardReader,
  required ListCompareClipboardWriter listCompareClipboardWriter,
  required NumberBaseFilePicker numberBaseFilePicker,
  required NumberBaseFileSaver numberBaseFileSaver,
  required NumberBaseClipboardReader numberBaseClipboardReader,
  required NumberBaseClipboardWriter numberBaseClipboardWriter,
  required TextAnalyzeFilePicker textAnalyzeFilePicker,
  required TextAnalyzeFileSaver textAnalyzeFileSaver,
  required TextAnalyzeClipboardReader textAnalyzeClipboardReader,
  required TextAnalyzeClipboardWriter textAnalyzeClipboardWriter,
  required TextCompareFilePicker textCompareLeftFilePicker,
  required TextCompareFilePicker textCompareRightFilePicker,
  required TextCompareFileSaver textCompareFileSaver,
  required TextCompareClipboardReader textCompareLeftClipboardReader,
  required TextCompareClipboardReader textCompareRightClipboardReader,
  required TextCompareClipboardWriter textCompareClipboardWriter,
  required TextEscapeFilePicker textEscapeFilePicker,
  required TextEscapeFileSaver textEscapeFileSaver,
  required TextEscapeClipboardReader textEscapeClipboardReader,
  required TextEscapeClipboardWriter textEscapeClipboardWriter,
  required TextTransformFilePicker textTransformFilePicker,
  required TextTransformFileSaver textTransformFileSaver,
  required TextTransformClipboardReader textTransformClipboardReader,
  required TextTransformClipboardWriter textTransformClipboardWriter,
  required TextUnescapeFilePicker textUnescapeFilePicker,
  required TextUnescapeFileSaver textUnescapeFileSaver,
  required TextUnescapeClipboardReader textUnescapeClipboardReader,
  required TextUnescapeClipboardWriter textUnescapeClipboardWriter,
  required SqlFormatFilePicker sqlFormatFilePicker,
  required SqlFormatFileSaver sqlFormatFileSaver,
  required SqlFormatClipboardReader sqlFormatClipboardReader,
  required SqlFormatClipboardWriter sqlFormatClipboardWriter,
  required XmlFormatFilePicker xmlFormatFilePicker,
  required XmlFormatFileSaver xmlFormatFileSaver,
  required XmlFormatClipboardReader xmlFormatClipboardReader,
  required XmlFormatClipboardWriter xmlFormatClipboardWriter,
  TypePeriodicService Function()? typePeriodicServiceFactory,

  DotnetScaffoldOperationService? dotnetLibraryScaffoldService,
  String initialLocation = '/',
}) {
  String localeTag() => languageController.localeTag;

  return GoRouter(
    refreshListenable: languageController,
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: '/terminal/type-periodic',
        builder: (context, state) => TypePeriodicPage(
          catalog: catalog,
          localeTag: localeTag(),
          serviceFactory: typePeriodicServiceFactory,
        ),
      ),
      GoRoute(
        path: '/dotnet/test',
        builder: (context, state) =>
            DotnetTestPage(catalog: catalog, localeTag: localeTag()),
      ),
      GoRoute(
        path: '/dotnet/build',
        builder: (context, state) =>
            DotnetBuildPage(catalog: catalog, localeTag: localeTag()),
      ),
      GoRoute(
        path: '/dotnet/clean',
        builder: (context, state) =>
            DotnetCleanPage(catalog: catalog, localeTag: localeTag()),
      ),
      GoRoute(
        path: '/dotnet/bump',
        builder: (context, state) =>
            DotnetBumpPage(catalog: catalog, localeTag: localeTag()),
      ),

      GoRoute(
        path: '/dotnet/init-lib',
        builder: (context, state) => DotnetLibraryPage(
          localeTag: localeTag(),
          service: dotnetLibraryScaffoldService,
        ),
      ),
      GoRoute(
        path: '/dotnet/init-min',
        builder: (context, state) => MinimalLibraryPage(localeTag: localeTag()),
      ),
      if (updateChecksEnabled && updateChecker != null)
        GoRoute(
          path: '/update/check',
          builder: (context, state) => UpdatePage(
            catalog: catalog,
            localeTag: localeTag(),
            checker: updateChecker,
            applier: updateApplier,
          ),
        ),
      GoRoute(
        path: '/card/generate',
        builder: (context, state) => CardPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: cardService,
          clipboardWriter: cardClipboardWriter,
          fileSaver: cardFileSaver,
          outputEncoder: cardOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/document/generate',
        builder: (context, state) => IdentityDocumentPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: identityDocumentService,
          clipboardWriter: identityDocumentClipboardWriter,
          fileSaver: identityDocumentFileSaver,
          outputEncoder: identityDocumentOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/person/generate',
        builder: (context, state) => PersonPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: personService,
          clipboardWriter: personClipboardWriter,
          fileSaver: personFileSaver,
          outputEncoder: personOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/uuid/generate',
        builder: (context, state) => UuidPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: uuidService,
          clipboardWriter: uuidClipboardWriter,
          fileSaver: uuidFileSaver,
          outputEncoder: uuidOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/password/generate',
        builder: (context, state) => PasswordPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: passwordService,
          clipboardWriter: passwordClipboardWriter,
          fileSaver: passwordFileSaver,
          outputEncoder: passwordOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/lorem/generate',
        builder: (context, state) => LoremPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: loremService,
          clipboardWriter: loremClipboardWriter,
          fileSaver: loremFileSaver,
          outputEncoder: loremOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/checksum/generate',
        builder: (context, state) => ChecksumGeneratePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: checksumGenerateService,
          filePicker: checksumGenerateFilePicker,
          clipboardReader: checksumGenerateClipboardReader,
          clipboardWriter: checksumGenerateClipboardWriter,
          fileSaver: checksumGenerateFileSaver,
          outputEncoder: checksumGenerateOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/jwt/create',
        builder: (context, state) => JwtCreatePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: jwtCreateService,
          filePicker: jwtCreateFilePicker,
          clipboardReader: jwtCreateClipboardReader,
          clipboardWriter: jwtCreateClipboardWriter,
          fileSaver: jwtCreateFileSaver,
        ),
      ),
      GoRoute(
        path: '/jwt/inspect',
        builder: (context, state) => JwtInspectPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: jwtInspectService,
          filePicker: jwtInspectFilePicker,
          clipboardReader: jwtInspectClipboardReader,
          clipboardWriter: jwtInspectClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/qr/decode',
        builder: (context, state) => QrDecodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: qrDecodeService,
          filePicker: qrDecodeFilePicker,
          clipboardWriter: qrDecodeClipboardWriter,
          fileSaver: qrDecodeFileSaver,
        ),
      ),
      GoRoute(
        path: '/qr/encode',
        builder: (context, state) => QrEncodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: qrEncodeService,
          filePicker: qrEncodeFilePicker,
          clipboardReader: qrEncodeClipboardReader,
          fileSaver: qrEncodeFileSaver,
        ),
      ),
      GoRoute(
        path: '/url/decode',
        builder: (context, state) => UrlDecodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: urlDecodeService,
          filePicker: urlDecodeFilePicker,
          clipboardReader: urlDecodeClipboardReader,
          clipboardWriter: urlDecodeClipboardWriter,
          fileSaver: urlDecodeFileSaver,
          outputEncoder: urlDecodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/html/decode',
        builder: (context, state) => HtmlDecodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: htmlDecodeService,
          filePicker: htmlDecodeFilePicker,
          clipboardReader: htmlDecodeClipboardReader,
          clipboardWriter: htmlDecodeClipboardWriter,
          fileSaver: htmlDecodeFileSaver,
          outputEncoder: htmlDecodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/hash/generate',
        builder: (context, state) => HashGeneratePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: hashGenerateService,
          filePicker: hashGenerateFilePicker,
          clipboardReader: hashGenerateClipboardReader,
          clipboardWriter: hashGenerateClipboardWriter,
          fileSaver: hashGenerateFileSaver,
          outputEncoder: hashGenerateOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/html/encode',
        builder: (context, state) => HtmlEncodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: htmlEncodeService,
          filePicker: htmlEncodeFilePicker,
          clipboardReader: htmlEncodeClipboardReader,
          clipboardWriter: htmlEncodeClipboardWriter,
          fileSaver: htmlEncodeFileSaver,
          outputEncoder: htmlEncodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/url/encode',
        builder: (context, state) => UrlEncodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: urlEncodeService,
          filePicker: urlEncodeFilePicker,
          clipboardReader: urlEncodeClipboardReader,
          clipboardWriter: urlEncodeClipboardWriter,
          fileSaver: urlEncodeFileSaver,
          outputEncoder: urlEncodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/cipher/encode',
        builder: (context, state) => CipherEncodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: cipherEncodeService,
          filePicker: cipherEncodeFilePicker,
          clipboardReader: cipherEncodeClipboardReader,
          clipboardWriter: cipherEncodeClipboardWriter,
          fileSaver: cipherEncodeFileSaver,
          outputEncoder: cipherEncodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/cipher/decode',
        builder: (context, state) => CipherDecodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: cipherDecodeService,
          filePicker: cipherDecodeFilePicker,
          clipboardReader: cipherDecodeClipboardReader,
          clipboardWriter: cipherDecodeClipboardWriter,
          fileSaver: cipherDecodeFileSaver,
          outputEncoder: cipherDecodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/alphabet/encode',
        builder: (context, state) => AlphabetEncodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: alphabetEncodeService,
          filePicker: alphabetEncodeFilePicker,
          clipboardReader: alphabetEncodeClipboardReader,
          clipboardWriter: alphabetEncodeClipboardWriter,
          fileSaver: alphabetEncodeFileSaver,
          outputEncoder: alphabetEncodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/alphabet/decode',
        builder: (context, state) => AlphabetDecodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: alphabetDecodeService,
          filePicker: alphabetDecodeFilePicker,
          clipboardReader: alphabetDecodeClipboardReader,
          clipboardWriter: alphabetDecodeClipboardWriter,
          fileSaver: alphabetDecodeFileSaver,
          outputEncoder: alphabetDecodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/gzip/compress',
        builder: (context, state) => GzipCompressPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: gzipCompressService,
          filePicker: gzipCompressFilePicker,
          clipboardReader: gzipCompressClipboardReader,
          fileSaver: gzipCompressFileSaver,
        ),
      ),
      GoRoute(
        path: '/gzip/decompress',
        builder: (context, state) => GzipDecompressPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: gzipDecompressService,
          filePicker: gzipDecompressFilePicker,
          clipboardWriter: gzipDecompressClipboardWriter,
          fileSaver: gzipDecompressFileSaver,
        ),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => AnimatedBuilder(
          animation: languageController,
          builder: (context, _) {
            final titleStyle = _homeTitleStyle(context);
            return HomeFrame(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // The heading: the mark, then the name over the description.
                  HomeHeading(
                    nameText: catalog.lookup(localeTag(), 'app.name'),
                    nameStyle: titleStyle,
                    name: Semantics(
                      key: const Key('app-title-heading'),
                      header: true,
                      child: Text(
                        catalog.lookup(localeTag(), 'app.name'),
                        style: titleStyle,
                      ),
                    ),
                    description: Text(
                      catalog.lookup(localeTag(), 'app.description'),
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: BifrostColors.of(context).muted),
                    ),
                  ),
                  const SizedBox(height: BifrostSpace.s32),
                  HomeGrid(
                    children: <Widget>[
                      for (final tool in _homeTools)
                        if (tool.path != _updatePath ||
                            (updateChecksEnabled && updateChecker != null))
                          _HomeToolButton(
                            tool: tool,
                            label: catalog.lookup(localeTag(), tool.label),
                          ),
                    ],
                  ),
                  const SizedBox(height: BifrostSpace.s40),
                  HomePanels(
                    panelMaxWidth: _preferencePanelMax,
                    first: _ThemePreferencePanel(
                      controller: themeController,
                      catalog: catalog,
                      localeTag: localeTag(),
                    ),
                    second: _LanguagePreferencePanel(
                      controller: languageController,
                      catalog: catalog,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      GoRoute(
        path: '/project/from-template',
        builder: (context, state) =>
            ProjectTemplatePage(localeTag: localeTag()),
      ),
      GoRoute(
        path: '/dotnet/tag',
        builder: (context, state) => DotnetTagPage(localeTag: localeTag()),
      ),
      GoRoute(
        path: '/dotnet/init-project',
        builder: (context, state) => DotnetProjectPage(localeTag: localeTag()),
      ),
      GoRoute(
        path: '/cron/parse',
        builder: (context, state) => CronPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: cronService,
          currentTime: currentTime,
          filePicker: cronFilePicker,
        ),
      ),
      GoRoute(
        path: '/date/convert',
        builder: (context, state) => DatePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: dateService,
          filePicker: dateFilePicker,
        ),
      ),
      GoRoute(
        path: '/json/array-to-table',
        builder: (context, state) => JsonTablePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: jsonTableService,
          filePicker: jsonTableFilePicker,
        ),
      ),
      GoRoute(
        path: '/json/array-to-csv',
        builder: (context, state) => JsonCsvPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: jsonCsvService,
          filePicker: jsonCsvFilePicker,
          fileSaver: jsonCsvFileSaver,
        ),
      ),
      GoRoute(
        path: '/json/to-yaml',
        builder: (context, state) => JsonYamlPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: jsonYamlService,
          filePicker: jsonYamlFilePicker,
          fileSaver: jsonYamlFileSaver,
        ),
      ),
      GoRoute(
        path: '/json/format',
        builder: (context, state) => JsonFormatPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: jsonFormatService,
          filePicker: jsonFormatFilePicker,
          fileSaver: jsonFormatFileSaver,
          clipboardReader: jsonFormatClipboardReader,
          clipboardWriter: jsonFormatClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/number/convert-base',
        builder: (context, state) => NumberBasePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: numberBaseService,
          filePicker: numberBaseFilePicker,
          fileSaver: numberBaseFileSaver,
          clipboardReader: numberBaseClipboardReader,
          clipboardWriter: numberBaseClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/base64/decode',
        builder: (context, state) => Base64DecodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: base64DecodeService,
          filePicker: base64DecodeFilePicker,
          fileSaver: base64DecodeFileSaver,
          clipboardReader: base64DecodeClipboardReader,
          clipboardWriter: base64DecodeClipboardWriter,
          previewDecoder: base64DecodePreviewDecoder,
        ),
      ),
      GoRoute(
        path: '/certificate/inspect',
        builder: (context, state) => CertificateInspectPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: certificateInspectService,
          filePicker: certificateInspectFilePicker,
          clipboardReader: certificateInspectClipboardReader,
          clipboardWriter: certificateInspectClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/certificate/convert',
        builder: (context, state) => CertificateConvertPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: certificateConvertService,
          filePicker: certificateConvertFilePicker,
          fileSaver: certificateConvertFileSaver,
          clipboardReader: certificateConvertClipboardReader,
          clipboardWriter: certificateConvertClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/base64/encode',
        builder: (context, state) => Base64EncodePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: base64EncodeService,
          filePicker: base64EncodeFilePicker,
          fileSaver: base64EncodeFileSaver,
          clipboardReader: base64EncodeClipboardReader,
          clipboardWriter: base64EncodeClipboardWriter,
          outputEncoder: base64EncodeOutputEncoder,
        ),
      ),
      GoRoute(
        path: '/text/escape',
        builder: (context, state) => TextEscapePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: textEscapeService,
          filePicker: textEscapeFilePicker,
          fileSaver: textEscapeFileSaver,
          clipboardReader: textEscapeClipboardReader,
          clipboardWriter: textEscapeClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/text/unescape',
        builder: (context, state) => TextUnescapePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: textUnescapeService,
          filePicker: textUnescapeFilePicker,
          fileSaver: textUnescapeFileSaver,
          clipboardReader: textUnescapeClipboardReader,
          clipboardWriter: textUnescapeClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/text/transform',
        builder: (context, state) => TextTransformPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: textTransformService,
          filePicker: textTransformFilePicker,
          fileSaver: textTransformFileSaver,
          clipboardReader: textTransformClipboardReader,
          clipboardWriter: textTransformClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/text/analyze',
        builder: (context, state) => TextAnalyzePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: textAnalyzeService,
          filePicker: textAnalyzeFilePicker,
          fileSaver: textAnalyzeFileSaver,
          clipboardReader: textAnalyzeClipboardReader,
          clipboardWriter: textAnalyzeClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/text/compare',
        builder: (context, state) => TextComparePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: textCompareService,
          leftFilePicker: textCompareLeftFilePicker,
          rightFilePicker: textCompareRightFilePicker,
          fileSaver: textCompareFileSaver,
          leftClipboardReader: textCompareLeftClipboardReader,
          rightClipboardReader: textCompareRightClipboardReader,
          clipboardWriter: textCompareClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/list/compare',
        builder: (context, state) => ListComparePage(
          catalog: catalog,
          localeTag: localeTag(),
          service: listCompareService,
          leftFilePicker: listCompareLeftFilePicker,
          rightFilePicker: listCompareRightFilePicker,
          fileSaver: listCompareFileSaver,
          leftClipboardReader: listCompareLeftClipboardReader,
          rightClipboardReader: listCompareRightClipboardReader,
          clipboardWriter: listCompareClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/sql/format',
        builder: (context, state) => SqlFormatPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: sqlFormatService,
          filePicker: sqlFormatFilePicker,
          fileSaver: sqlFormatFileSaver,
          clipboardReader: sqlFormatClipboardReader,
          clipboardWriter: sqlFormatClipboardWriter,
        ),
      ),
      GoRoute(
        path: '/xml/format',
        builder: (context, state) => XmlFormatPage(
          catalog: catalog,
          localeTag: localeTag(),
          service: xmlFormatService,
          filePicker: xmlFormatFilePicker,
          fileSaver: xmlFormatFileSaver,
          clipboardReader: xmlFormatClipboardReader,
          clipboardWriter: xmlFormatClipboardWriter,
        ),
      ),
    ],
  );
}

/// The path of the update check, on home only where update checks are on
/// (native builds).
const _updatePath = '/update/check';

/// The widest a preference panel gets.
const double _preferencePanelMax = 520;

/// A tool on home: its button's Key, the path it opens and the catalog
/// entry of its label.
typedef _HomeTool = ({Key key, String path, String label});

/// Home's tools, in the order home lists them (the order they were added,
/// which the browser tests and the Tab order rely on).
const _homeTools = <_HomeTool>[
  (
    key: Key('open-dotnet-test'),
    path: '/dotnet/test',
    label: 'dotnet.testTitle',
  ),
  (key: Key('open-dotnet-build'), path: '/dotnet/build', label: 'dotnet.title'),
  (
    key: Key('open-dotnet-clean'),
    path: '/dotnet/clean',
    label: 'dotnetClean.title',
  ),
  (
    key: Key('open-dotnet-bump'),
    path: '/dotnet/bump',
    label: 'dotnetBump.title',
  ),
  (
    key: Key('open-dotnet-init-min'),
    path: '/dotnet/init-min',
    label: 'dotnetMinimal.title',
  ),
  (
    key: Key('open-type-periodic'),
    path: '/terminal/type-periodic',
    label: 'typePeriodic.openAction',
  ),
  (
    key: Key('open-update-check'),
    path: '/update/check',
    label: 'update.openAction',
  ),
  (
    key: Key('open-checksum-generate'),
    path: '/checksum/generate',
    label: 'checksumGenerate.openAction',
  ),
  (key: Key('open-cron'), path: '/cron/parse', label: 'cron.openAction'),
  (
    key: Key('open-json-table'),
    path: '/json/array-to-table',
    label: 'jsonTable.openAction',
  ),
  (
    key: Key('open-json-csv'),
    path: '/json/array-to-csv',
    label: 'jsonCsv.openAction',
  ),
  (
    key: Key('open-json-yaml'),
    path: '/json/to-yaml',
    label: 'jsonYaml.openAction',
  ),
  (
    key: Key('open-json-format'),
    path: '/json/format',
    label: 'jsonFormat.openAction',
  ),
  (
    key: Key('open-sql-format'),
    path: '/sql/format',
    label: 'sqlFormat.openAction',
  ),
  (
    key: Key('open-xml-format'),
    path: '/xml/format',
    label: 'xmlFormat.openAction',
  ),
  (key: Key('open-date'), path: '/date/convert', label: 'date.openAction'),
  (
    key: Key('open-number-base'),
    path: '/number/convert-base',
    label: 'numberBase.openAction',
  ),
  (
    key: Key('open-base64-decode'),
    path: '/base64/decode',
    label: 'base64Decode.openAction',
  ),
  (
    key: Key('open-base64-encode'),
    path: '/base64/encode',
    label: 'base64Encode.openAction',
  ),
  (
    key: Key('open-text-escape'),
    path: '/text/escape',
    label: 'textEscape.openAction',
  ),
  (
    key: Key('open-text-unescape'),
    path: '/text/unescape',
    label: 'textUnescape.openAction',
  ),
  (
    key: Key('open-text-transform'),
    path: '/text/transform',
    label: 'textTransform.openAction',
  ),
  (
    key: Key('open-text-compare'),
    path: '/text/compare',
    label: 'textCompare.openAction',
  ),
  (
    key: Key('open-list-compare'),
    path: '/list/compare',
    label: 'listCompare.openAction',
  ),
  (
    key: Key('open-text-analyze'),
    path: '/text/analyze',
    label: 'textAnalyze.openAction',
  ),
  (
    key: Key('open-certificate-inspect'),
    path: '/certificate/inspect',
    label: 'certificateInspect.openAction',
  ),
  (
    key: Key('open-certificate-convert'),
    path: '/certificate/convert',
    label: 'certificateConvert.openAction',
  ),
  (
    key: Key('open-gzip-compress'),
    path: '/gzip/compress',
    label: 'gzipCompress.openAction',
  ),
  (
    key: Key('open-gzip-decompress'),
    path: '/gzip/decompress',
    label: 'gzipDecompress.openAction',
  ),
  (key: Key('open-lorem'), path: '/lorem/generate', label: 'lorem.openAction'),
  (
    key: Key('open-password'),
    path: '/password/generate',
    label: 'password.openAction',
  ),
  (key: Key('open-uuid'), path: '/uuid/generate', label: 'uuid.openAction'),
  (key: Key('open-card'), path: '/card/generate', label: 'card.openAction'),
  (
    key: Key('open-identity-document'),
    path: '/document/generate',
    label: 'document.openAction',
  ),
  (
    key: Key('open-person'),
    path: '/person/generate',
    label: 'person.openAction',
  ),
  (
    key: Key('open-hash-generate'),
    path: '/hash/generate',
    label: 'hashGenerate.openAction',
  ),
  (
    key: Key('open-html-encode'),
    path: '/html/encode',
    label: 'htmlEncode.openAction',
  ),
  (
    key: Key('open-url-encode'),
    path: '/url/encode',
    label: 'urlEncode.openAction',
  ),
  (
    key: Key('open-cipher-encode'),
    path: '/cipher/encode',
    label: 'cipherEncode.openAction',
  ),
  (
    key: Key('open-cipher-decode'),
    path: '/cipher/decode',
    label: 'cipherDecode.openAction',
  ),
  (
    key: Key('open-alphabet-encode'),
    path: '/alphabet/encode',
    label: 'alphabetEncode.openAction',
  ),
  (
    key: Key('open-alphabet-decode'),
    path: '/alphabet/decode',
    label: 'alphabetDecode.openAction',
  ),
  (
    key: Key('open-url-decode'),
    path: '/url/decode',
    label: 'urlDecode.openAction',
  ),
  (
    key: Key('open-html-decode'),
    path: '/html/decode',
    label: 'htmlDecode.openAction',
  ),
  (
    key: Key('open-jwt-create'),
    path: '/jwt/create',
    label: 'jwtCreate.openAction',
  ),
  (
    key: Key('open-jwt-inspect'),
    path: '/jwt/inspect',
    label: 'jwtInspect.openAction',
  ),
  (
    key: Key('open-qr-encode'),
    path: '/qr/encode',
    label: 'qrEncode.openAction',
  ),
  (
    key: Key('open-qr-decode'),
    path: '/qr/decode',
    label: 'qrDecode.openAction',
  ),
  (
    key: Key('open-dotnet-library'),
    path: '/dotnet/init-lib',
    label: 'dotnetScaffold.title',
  ),
  (
    key: Key('open-project-template'),
    path: '/project/from-template',
    label: 'scaffold.title',
  ),
  (key: Key('open-dotnet-tag'), path: '/dotnet/tag', label: 'dotnetTag.title'),
  (
    key: Key('open-dotnet-project'),
    path: '/dotnet/init-project',
    label: 'dotnetProject.title',
  ),
];

/// The name's style on home: the display style of the window class, as a
/// page's title in Bifrost's page header.
TextStyle? _homeTitleStyle(BuildContext context) {
  final text = Theme.of(context).textTheme;
  return switch (context.bifrostWindowClass) {
    BifrostWindowClass.compact => text.displaySmall,
    BifrostWindowClass.medium => text.displayMedium,
    _ => text.displayLarge,
  };
}

/// A tool's button on home: the theme's own `ElevatedButton`, its label at
/// the start (it wraps, never cut) and a chevron at the end, in the muted
/// colour and the button's own icon size: a mark of where the button leads,
/// it does not grow with the text, so that large text keeps the room for the
/// label. The chevron is left out of semantics: the button's name is its
/// label alone.
final class _HomeToolButton extends StatelessWidget {
  const _HomeToolButton({required this.tool, required this.label});

  final _HomeTool tool;
  final String label;

  @override
  Widget build(BuildContext context) => ElevatedButton(
    key: tool.key,
    onPressed: () => context.go(tool.path),
    child: Row(
      children: <Widget>[
        Expanded(child: Text(label)),
        const SizedBox(width: BifrostSpace.s8),
        ExcludeSemantics(
          child: Icon(
            Icons.chevron_right,
            color: BifrostColors.of(context).muted,
          ),
        ),
      ],
    ),
  );
}

final class _ThemePreferencePanel extends StatelessWidget {
  const _ThemePreferencePanel({
    required this.controller,
    required this.catalog,
    required this.localeTag,
  });

  final ThemePreferenceController controller;
  final MessageCatalog catalog;
  final String localeTag;

  String _message(String key) => catalog.lookup(localeTag, 'theme.$key');

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final selectedLabel = switch (controller.mode) {
          ThemeMode.system => _message('system'),
          ThemeMode.light => _message('light'),
          ThemeMode.dark => _message('dark'),
        };
        final statusTheme = localeTag == 'pt-BR'
            ? selectedLabel.toLowerCase()
            : selectedLabel;
        final status = switch (controller.status) {
          ThemePreferenceStatus.idle => null,
          ThemePreferenceStatus.saving => _message('saving'),
          ThemePreferenceStatus.saved => _message(
            'saved',
          ).replaceFirst('{theme}', statusTheme),
          ThemePreferenceStatus.notSaved => _message(
            'notSaved',
          ).replaceFirst('{theme}', statusTheme),
        };

        return Semantics(
          container: true,
          explicitChildNodes: true,
          child: ResultPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _message('title'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: BifrostSpace.s8),
                Text(_message('description')),
                const SizedBox(height: BifrostSpace.s16),
                Text(
                  _message('label'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: BifrostSpace.s8),
                SegmentedButton<ThemeMode>(
                  key: const Key('theme-selector'),
                  direction: Axis.vertical,
                  showSelectedIcon: true,
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(_message('system')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(_message('light')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(_message('dark')),
                    ),
                  ],
                  selected: {controller.mode},
                  onSelectionChanged: (selection) {
                    unawaited(controller.select(selection.single));
                  },
                ),
                if (status != null) ...[
                  const SizedBox(height: BifrostSpace.s12),
                  _preferenceStatus(
                    Semantics(
                      key: const Key('theme-status'),
                      liveRegion: true,
                      container: true,
                      child: Text(status),
                    ),
                    notSaved:
                        controller.status == ThemePreferenceStatus.notSaved,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

final class _LanguagePreferencePanel extends StatelessWidget {
  const _LanguagePreferencePanel({
    required this.controller,
    required this.catalog,
  });

  final LanguagePreferenceController controller;
  final MessageCatalog catalog;

  String _message(String key) =>
      catalog.lookup(controller.localeTag, 'language.$key');

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final selectedLabel = _message(controller.localeTag);
        final status = switch (controller.status) {
          LanguagePreferenceStatus.idle => null,
          LanguagePreferenceStatus.saving => _message('saving'),
          LanguagePreferenceStatus.saved => _message(
            'saved',
          ).replaceFirst('{language}', selectedLabel),
          LanguagePreferenceStatus.notSaved => _message(
            'notSaved',
          ).replaceFirst('{language}', selectedLabel),
        };

        return Semantics(
          container: true,
          explicitChildNodes: true,
          child: ResultPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _message('title'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: BifrostSpace.s8),
                Text(_message('description')),
                const SizedBox(height: BifrostSpace.s16),
                Text(
                  _message('label'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: BifrostSpace.s8),
                SegmentedButton<String>(
                  key: const Key('language-selector'),
                  direction: Axis.vertical,
                  showSelectedIcon: true,
                  segments: [
                    ButtonSegment(value: 'en', label: Text(_message('en'))),
                    ButtonSegment(
                      value: 'pt-BR',
                      label: Text(_message('pt-BR')),
                    ),
                  ],
                  selected: {controller.localeTag},
                  onSelectionChanged: (selection) {
                    unawaited(controller.select(selection.single));
                  },
                ),
                if (status != null) ...[
                  const SizedBox(height: BifrostSpace.s12),
                  _preferenceStatus(
                    Semantics(
                      key: const Key('language-status'),
                      liveRegion: true,
                      container: true,
                      child: Text(status),
                    ),
                    notSaved:
                        controller.status == LanguagePreferenceStatus.notSaved,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A preference's status [line]: "not saved" (the choice holds for this
/// session only) drawn as a warning, "saving" and "saved" plain. One
/// [StatusLine] whatever the status, so that the live region keeps its
/// node when saving ends in "not saved" (ruling C40).
Widget _preferenceStatus(Widget line, {required bool notSaved}) => StatusLine(
  kind: notSaved ? StatusKind.warning : StatusKind.plain,
  child: line,
);
