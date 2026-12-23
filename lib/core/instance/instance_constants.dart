abstract final class InstanceConstants {
  static const int apiCodeVersion = 1;
  static const String defaultApiBaseUrl = 'https://chat.racingtalk.com.br/api';
  static const String defaultGatewayUrl = 'wss://chat.racingtalk.com.br/gateway';
  static const String defaultInstanceInputUrl = 'chat.racingtalk.com.br';
  static const String canaryApiBaseUrl = 'https://canary.fluxer.com/api/v1';
  static const String canaryInstanceInputUrl = 'canary.fluxer.com';
  static const String defaultTermsUrl = 'https://chat.racingtalk.com.br/termos';
  static const String defaultPrivacyUrl = 'https://chat.racingtalk.com.br/privacidade';
  static const String helpCenterUrl = 'https://chat.racingtalk.com.br/seguranca';
  static const String defaultProductName = 'RacingTalk';
  static const String defaultPremiumProductName = 'Premium';
  static const int maxRecentInstances = 5;

  static const Set<String> officialInstanceHosts = <String>{
    'fluxer.app',
    'web.fluxer.app',
    'canary.fluxer.app',
    'web.canary.fluxer.app',
    'fluxer.com',
    'web.fluxer.com',
    'canary.fluxer.com',
    'web.canary.fluxer.com',
  };
}
