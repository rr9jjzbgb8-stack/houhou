// Houhou – écran d'accueil (phase 0) : branché sur la CHARTE (packages/charte/tokens.json)
// Règle : aucune couleur écrite en dur ici. Tout vient de `charte` / `palette(mode)`.
// Les catégories viennent de packages/categories/categories.json (les catégories « demo_seulement »
// ne sont jamais affichées dans la version publique : Apple 1.7).
import React, { useEffect, useRef, useState } from 'react';
import { Animated, Easing, Linking, Modal, Pressable, StyleSheet, Text, View, useColorScheme } from 'react-native';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import Svg, { Circle, Defs, Ellipse, G, LinearGradient, Path, Rect, Stop } from 'react-native-svg';
import { charte, palette, estNuit, type Mode } from '../../packages/charte/tokens';
import cats from '../../packages/categories/categories.json';

const H = charte.hibou, K = charte.communs;
const AnimatedG = Animated.createAnimatedComponent(G);

/* ---------- La mascotte (dessin verrouillé : ne pas modifier les proportions) ---------- */
function Hibou({ taille = 92 }: { taille?: number }) {
  const regard = useRef(new Animated.Value(0)).current;
  const flotte = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    const d = charte.animations.regard;
    const r = Animated.loop(Animated.sequence([
      Animated.timing(regard, { toValue: -3, duration: d, easing: Easing.inOut(Easing.quad), useNativeDriver: false }),
      Animated.delay(1600),
      Animated.timing(regard, { toValue: 3, duration: d * 2, easing: Easing.inOut(Easing.quad), useNativeDriver: false }),
      Animated.delay(1600),
      Animated.timing(regard, { toValue: 0, duration: d, useNativeDriver: false }),
    ]));
    const f = Animated.loop(Animated.sequence([
      Animated.timing(flotte, { toValue: -5, duration: charte.animations.levitation / 2, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
      Animated.timing(flotte, { toValue: 0, duration: charte.animations.levitation / 2, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
    ]));
    r.start(); f.start();
    return () => { r.stop(); f.stop(); };
  }, []);
  return (
    <Animated.View style={{ transform: [{ translateY: flotte }] }}>
      <Svg width={taille} height={taille} viewBox="0 0 100 100">
        <Defs>
          <LinearGradient id="hib" x1="0" y1="0" x2="1" y2="1">
            <Stop offset="0" stopColor={H.degrade[0]} /><Stop offset=".55" stopColor={H.degrade[1]} /><Stop offset="1" stopColor={H.degrade[2]} />
          </LinearGradient>
        </Defs>
        <Path d="M29 30 L24 8 L46 22z M71 30 L76 8 L54 22z" fill={H.aigrettes} />
        <Path d="M50 97 C39 78 10 62 10 42 A40 40 0 1 1 90 42 C90 62 61 78 50 97z" fill="url(#hib)" />
        <Circle cx={36} cy={40} r={13} fill={H.yeux} /><Circle cx={64} cy={40} r={13} fill={H.yeux} />
        <AnimatedG x={regard as any}>
          <Circle cx={38} cy={42} r={6} fill={H.pupilles} /><Circle cx={66} cy={42} r={6} fill={H.pupilles} />
          <Circle cx={40} cy={39.5} r={2} fill={H.yeux} /><Circle cx={68} cy={39.5} r={2} fill={H.yeux} />
        </AnimatedG>
        <G stroke={H.pupilles} strokeWidth={3.5} strokeLinecap="round" fill="none">
          <Path d="M27 21 Q36 17 45 21" /><Path d="M55 21 Q64 17 73 21" />
        </G>
        <Path d="M45 54 L55 54 L50 63z" fill={H.bec} />
      </Svg>
    </Animated.View>
  );
}

/* ---------- Bande d'immeubles du bas (identité : ne jamais la supprimer) ---------- */
function Immeubles({ mode }: { mode: Mode }) {
  const p = palette(mode);
  const blocs = [[0, 46, 30], [34, 30, 52], [70, 40, 38], [116, 28, 60], [150, 44, 42], [200, 34, 56], [240, 40, 34], [286, 30, 62], [322, 46, 44], [372, 30, 50]];
  return (
    <Svg width="100%" height={charte.dimensions.immeubles.hauteur} viewBox="0 0 400 104" preserveAspectRatio="xMidYMax slice" style={s.immeubles} pointerEvents="none">
      {blocs.map(([x, w, h], i) => (
        <G key={i}>
          <Rect x={x} y={104 - h} width={w} height={h + 4} rx={3} fill={p.immeuble} />
          {[0, 1, 2].map(r => [0, 1].map(c => (r * 16 + 12 < h) && ((i + r + c) % 3 !== 0)
            ? <Rect key={`${r}${c}`} x={x + 6 + c * 12} y={104 - h + 8 + r * 16} width={5} height={7} rx={1} fill={p.fenetre} /> : null))}
        </G>
      ))}
    </Svg>
  );
}

/* ---------- Écran d'accueil ---------- */
function Accueil() {
  const systeme = useColorScheme();
  const [mode, setMode] = useState<Mode>(estNuit() ? 'nuit' : 'jour');
  useEffect(() => { const t = setInterval(() => setMode(estNuit() ? 'nuit' : 'jour'), 60000); return () => clearInterval(t); }, [systeme]);
  const p = palette(mode);
  const [signaler, setSignaler] = useState(false);
  const publiques = cats.categories.filter(c => c.publication !== 'demo_seulement' && c.publication !== 'desactivee' && c.code !== 'sos');
  const boutonFond = Array.isArray(p.bouton) ? p.bouton[0] : p.bouton;
  const info = p.info[0];

  return (
    <View style={{ flex: 1, backgroundColor: p.fond }}>
      {/* Le fond de carte réel (Mapbox, style généré depuis la charte) viendra ici en phase 1 */}
      <View style={[StyleSheet.absoluteFill, { backgroundColor: p.carte }]}>
        <Svg width="100%" height="100%" viewBox="0 0 400 800" preserveAspectRatio="xMidYMid slice">
          <Ellipse cx={200} cy={420} rx={176} ry={132} fill="none" stroke={p.radar} strokeWidth={8} />
          <Path d="M0 520 C 60 500, 90 450, 140 420 S 200 400, 230 420 S 300 450, 400 480" stroke={p.seine} strokeWidth={13} fill="none" strokeLinecap="round" />
        </Svg>
      </View>

      <SafeAreaView edges={['top']}>
        <View style={s.barre}>
          <Text style={[s.logo, { color: p.texte }]}>Houhou</Text>
          <Text style={[s.beta, { backgroundColor: K.jaune[0], color: charte.jour.texte }]}>bêta</Text>
          <View style={{ flex: 1 }} />
          <Pressable accessibilityRole="button" accessibilityLabel="SOS : appeler les secours" onPress={() => Linking.openURL('tel:112')}
            style={[s.sos, { backgroundColor: K.sos[1], shadowColor: K.sosOmbre }]}>
            <Text style={[s.sosTxt, { color: K.blanc }]}>SOS</Text>
          </Pressable>
          <View style={[s.rond, { backgroundColor: boutonFond, borderColor: p.boutonBord }]} />
        </View>
        <View style={[s.info, { backgroundColor: info }]}>
          <Text style={[s.infoTag, { backgroundColor: K.jaune[0], color: charte.jour.texte }]}>INFO</Text>
          <Text numberOfLines={1} style={[s.infoTxt, { color: K.blanc }]}>Sources officielles branchées en phase 2</Text>
        </View>
        <View style={s.rangee}>
          <View style={[s.direct, { backgroundColor: K.blanc, borderColor: charte.jour.texte }]}>
            <Text style={[s.directNb, { color: K.calme }]}>0</Text>
            <Text style={[s.directTxt, { color: K.calme }]}>CALME</Text>
          </View>
          <View style={[s.recherche, { backgroundColor: boutonFond, borderColor: p.boutonBord }]}>
            <Text style={[s.rechercheTxt, { color: p.texte }]}>Où vas-tu ?</Text>
          </View>
        </View>
      </SafeAreaView>

      <Immeubles mode={mode} />
      <SafeAreaView edges={['bottom']} style={s.dock}>
        <Pressable accessibilityRole="button" accessibilityLabel="Photo" style={[s.camera, { backgroundColor: K.blanc, borderColor: K.camera }]} />
        <Pressable accessibilityRole="button" accessibilityLabel="Signaler" onPress={() => setSignaler(true)}>
          <Hibou taille={charte.dimensions.hibouSignaler.taille} />
        </Pressable>
      </SafeAreaView>

      <Modal visible={signaler} transparent animationType="slide" onRequestClose={() => setSignaler(false)}>
        <Pressable style={[s.voile, { backgroundColor: K.voile }]} onPress={() => setSignaler(false)}>
          <View style={[s.feuille, { backgroundColor: p.carteFiche }]}>
            <Text style={[s.feuilleTitre, { color: p.texte }]}>Qu'est-ce qui se passe ?</Text>
            <View style={s.grille}>
              {publiques.map(c => (
                <Pressable key={c.code} onPress={() => setSignaler(false)} style={s.type} accessibilityRole="button" accessibilityLabel={c.libelle}>
                  <View style={[s.puce, { backgroundColor: (charte.categories as Record<string, string>)[c.code] }]} />
                  <Text style={[s.typeTxt, { color: p.texte }]}>{c.libelle}</Text>
                </Pressable>
              ))}
            </View>
            <Text style={[s.aide, { color: p.texte2 }]}>Danger pour quelqu'un ? Appelle d'abord le 112.</Text>
          </View>
        </Pressable>
      </Modal>
    </View>
  );
}

export default function App() {
  return <SafeAreaProvider><Accueil /></SafeAreaProvider>;
}

const D = charte.dimensions, T = charte.police.tailles;
const s = StyleSheet.create({
  barre: { flexDirection: 'row', alignItems: 'center', gap: 8, paddingHorizontal: 12, paddingTop: 6 },
  logo: { fontFamily: charte.police.famille, fontSize: T.logo, fontWeight: '700' },
  beta: { fontSize: T.petit - 1, fontWeight: '700', paddingHorizontal: 8, paddingVertical: 2, borderRadius: D.pastille.rayon, overflow: 'hidden' },
  sos: { height: D.sos.hauteur, paddingHorizontal: 14, borderRadius: D.pastille.rayon, justifyContent: 'center', shadowOpacity: 1, shadowRadius: 0, shadowOffset: { width: 0, height: 4 }, elevation: 4 },
  sosTxt: { fontWeight: '800', fontSize: 15, letterSpacing: 1 },
  rond: { width: D.menu.diametre, height: D.menu.diametre, borderRadius: D.menu.diametre / 2, borderWidth: 1.5 },
  info: { flexDirection: 'row', alignItems: 'center', gap: 8, borderRadius: D.pastille.rayon, height: 38, marginHorizontal: 12, marginTop: 8, paddingHorizontal: 8 },
  infoTag: { fontWeight: '800', fontSize: T.mini, paddingHorizontal: 9, paddingVertical: 3, borderRadius: D.pastille.rayon, overflow: 'hidden' },
  infoTxt: { flex: 1, fontWeight: '600', fontSize: T.petit + 1 },
  rangee: { flexDirection: 'row', alignItems: 'center', gap: 10, marginHorizontal: 12, marginTop: 10 },
  direct: { width: D.compteurDirect.diametre, height: D.compteurDirect.diametre, borderRadius: D.compteurDirect.diametre / 2, borderWidth: D.compteurDirect.bordure, alignItems: 'center', justifyContent: 'center' },
  directNb: { fontSize: 28, fontWeight: '800' },
  directTxt: { fontSize: 9, fontWeight: '800', letterSpacing: 1 },
  recherche: { flex: 1, height: D.recherche.hauteur, borderRadius: D.pastille.rayon, borderWidth: 1, justifyContent: 'center', paddingHorizontal: 18 },
  rechercheTxt: { fontSize: 18, fontWeight: '700' },
  immeubles: { position: 'absolute', left: 0, right: 0, bottom: 0 },
  dock: { position: 'absolute', left: 0, right: 0, bottom: 0, flexDirection: 'row', justifyContent: 'space-evenly', alignItems: 'center', paddingBottom: 10 },
  camera: { width: D.camera.diametre, height: D.camera.diametre, borderRadius: D.camera.diametre / 2, borderWidth: D.camera.anneau },
  voile: { flex: 1, justifyContent: 'flex-end' },
  feuille: { borderTopLeftRadius: D.feuille.rayon, borderTopRightRadius: D.feuille.rayon, padding: 18, paddingBottom: 34, gap: 14 },
  feuilleTitre: { fontSize: T.titre, fontWeight: '700' },
  grille: { flexDirection: 'row', flexWrap: 'wrap', gap: 10 },
  type: { width: '30%', minHeight: 86, alignItems: 'center', justifyContent: 'center', gap: 6 },
  puce: { width: 48, height: 48, borderRadius: 24 },
  typeTxt: { fontSize: T.petit, fontWeight: '700', textAlign: 'center' },
  aide: { fontSize: T.petit, textAlign: 'center' },
});
