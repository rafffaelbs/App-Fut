/// Endereço base do site somente leitura publicado no Cloudflare Pages.
const String kWebSiteBaseUrl = 'https://app-fut-site.pages.dev';

/// Monta o link completo de compartilhamento somente leitura de um grupo.
String buildGroupShareUrl(String token) => '$kWebSiteBaseUrl/#/g/$token';
