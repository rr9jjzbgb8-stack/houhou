// Permet à l'appli d'importer la charte et les catégories depuis packages/ (dépôt unique).
const { getDefaultConfig } = require('expo/metro-config');
const path = require('path');
const racine = path.resolve(__dirname, '../..');
const config = getDefaultConfig(__dirname);
config.watchFolders = [racine];
config.resolver.nodeModulesPaths = [path.resolve(__dirname, 'node_modules'), path.resolve(racine, 'node_modules')];
module.exports = config;
