import { Linking, StyleSheet, View } from 'react-native';
import { WebView } from 'react-native-webview';
import { CARTE_HTML } from './carteHtml';

// Écran carte réelle Houhou : Mapbox GL dans une WebView, style de la charte (nuit / jour).
// Le jeton public Mapbox vient de l'environnement, jamais du code versionné.
const JETON = process.env.EXPO_PUBLIC_MAPBOX_TOKEN ?? '';
const HTML = CARTE_HTML.replace('__MAPBOX_TOKEN__', JETON);

export default function EcranCarte() {
  return (
    <View style={styles.fond}>
      <WebView
        source={{ html: HTML, baseUrl: 'https://houhou.app/' }}
        originWhitelist={['*']}
        style={styles.fond}
        geolocationEnabled
        allowsInlineMediaPlayback
        bounces={false}
        setSupportMultipleWindows={false}
        onShouldStartLoadWithRequest={(r) => {
          if (r.url.startsWith('tel:') || r.url.startsWith('sms:')) {
            Linking.openURL(r.url);
            return false;
          }
          return true;
        }}
      />
    </View>
  );
}

const styles = StyleSheet.create({ fond: { flex: 1, backgroundColor: '#1E1A3E' } });
