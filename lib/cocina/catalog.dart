// Todo lo que hay en la cocina: ingredientes, utensilios y recipientes.
import 'model.dart';

const String kRefri = 'refri';
const String kAlacena = 'alacena';
const String kFrutero = 'frutero';
const String kCajon = 'cajon';
const String kGabinete = 'gabinete';
const String kGrifo = 'fregadero';

const List<Item> kItems = [
  // ---- Refrigerador
  Item('huevos', 'huevos', 'los', '🥚', Kind.ing, kRefri),
  Item('leche', 'leche', 'la', '🥛', Kind.ing, kRefri, liquid: true),
  Item('mantequilla', 'mantequilla', 'la', '🧈', Kind.ing, kRefri),
  Item('queso', 'queso', 'el', '🧀', Kind.ing, kRefri),
  Item('jamon', 'jamón', 'el', '🍖', Kind.ing, kRefri),
  Item('pollo', 'pechuga de pollo', 'la', '🍗', Kind.ing, kRefri),
  Item('carne', 'carne', 'la', '🥩', Kind.ing, kRefri),
  Item('pescado', 'filete de pescado', 'el', '🐟', Kind.ing, kRefri),
  Item('salchichas', 'salchichas', 'las', '🌭', Kind.ing, kRefri),
  Item('hielo', 'hielo', 'el', '🧊', Kind.ing, kRefri),
  Item('lechuga', 'lechuga', 'la', '🥬', Kind.ing, kRefri),
  // ---- Frutero y verduras
  Item('papas', 'papas', 'las', '🥔', Kind.ing, kFrutero),
  Item('cebolla', 'cebolla', 'la', '🧅', Kind.ing, kFrutero),
  Item('tomate', 'tomate', 'el', '🍅', Kind.ing, kFrutero),
  Item('zanahoria', 'zanahoria', 'la', '🥕', Kind.ing, kFrutero),
  Item('brocoli', 'brócoli', 'el', '🥦', Kind.ing, kFrutero),
  Item('maiz', 'choclo', 'el', '🌽', Kind.ing, kFrutero),
  Item('limones', 'limones', 'los', '🍋', Kind.ing, kFrutero),
  Item('naranjas', 'naranjas', 'las', '🍊', Kind.ing, kFrutero),
  Item('manzanas', 'manzana', 'la', '🍎', Kind.ing, kFrutero),
  Item('bananos', 'banano', 'el', '🍌', Kind.ing, kFrutero),
  Item('fresas', 'fresas', 'las', '🍓', Kind.ing, kFrutero),
  Item('pina', 'piña', 'la', '🍍', Kind.ing, kFrutero),
  Item('aguacate', 'aguacate', 'el', '🥑', Kind.ing, kFrutero),
  Item('maduro', 'plátano maduro', 'el', '🍌', Kind.ing, kFrutero),
  Item('verde', 'plátano verde', 'el', '🥒', Kind.ing, kFrutero),
  // ---- Alacena
  Item('arroz', 'arroz', 'el', '🍚', Kind.ing, kAlacena),
  Item('espagueti', 'espagueti', 'el', '🍝', Kind.ing, kAlacena),
  Item('fideos', 'fideos', 'los', '🍜', Kind.ing, kAlacena),
  Item('harina', 'harina', 'la', '🌾', Kind.ing, kAlacena),
  Item('azucar', 'azúcar', 'el', '🍬', Kind.ing, kAlacena, tiny: true),
  Item('sal', 'sal', 'la', '🧂', Kind.ing, kAlacena, tiny: true),
  Item('pimienta', 'pimienta', 'la', '⚫', Kind.ing, kAlacena, tiny: true),
  Item('canela', 'canela', 'la', '🍂', Kind.ing, kAlacena, tiny: true),
  Item('vainilla', 'vainilla', 'la', '🌼', Kind.ing, kAlacena, tiny: true),
  Item('aceite', 'aceite', 'el', '🌻', Kind.ing, kAlacena, liquid: true),
  Item('miel', 'miel', 'la', '🍯', Kind.ing, kAlacena, liquid: true),
  Item('cacao', 'cacao en polvo', 'el', '🍫', Kind.ing, kAlacena),
  Item('chocolate', 'chispas de chocolate', 'las', '🟤', Kind.ing, kAlacena),
  Item('avena', 'avena', 'la', '🌰', Kind.ing, kAlacena),
  Item('gelatina', 'gelatina de fresa', 'la', '🍮', Kind.ing, kAlacena),
  Item('salsa_tomate', 'salsa de tomate', 'la', '🥫', Kind.ing, kAlacena),
  Item('pan', 'pan', 'el', '🍞', Kind.ing, kAlacena),
  Item('panecillo', 'pan de hamburguesa', 'el', '🥯', Kind.ing, kAlacena),
  // ---- Lavaplatos
  Item('agua', 'agua', 'el', '💧', Kind.ing, kGrifo, liquid: true),
  // ---- Cajón de utensilios
  Item('cuchillo', 'cuchillo', 'el', '🔪', Kind.tool, kCajon),
  Item('cuchara', 'cuchara', 'la', '🥄', Kind.tool, kCajon),
  Item('cucharon', 'cucharón', 'el', '🥄', Kind.tool, kCajon, all: true),
  Item('tenedor', 'tenedor', 'el', '🍴', Kind.tool, kCajon),
  Item('espatula', 'espátula', 'la', '🏓', Kind.tool, kCajon),
  Item('pinzas', 'pinzas', 'las', '🥢', Kind.tool, kCajon),
  Item('batidor', 'batidor', 'el', '🌀', Kind.tool, kCajon),
  Item('manos', 'tus manos', 'las', '🙌', Kind.tool, kCajon),
  // ---- Gabinete de ollas y platos
  Item('sarten', 'sartén', 'la', '🍳', Kind.vessel, kGabinete),
  Item('olla', 'olla', 'la', '🍲', Kind.vessel, kGabinete),
  Item('bandeja', 'bandeja del horno', 'la', '🔳', Kind.vessel, kGabinete),
  Item('molde', 'molde', 'el', '🎂', Kind.vessel, kGabinete),
  Item('tazon', 'tazón', 'el', '🥣', Kind.vessel, kGabinete),
  Item('licuadora', 'licuadora', 'la', '🧃', Kind.vessel, kGabinete),
  Item('jarra', 'jarra', 'la', '🏺', Kind.vessel, kGabinete),
  Item('vaso', 'vaso', 'el', '🥤', Kind.vessel, kGabinete),
  Item('taza', 'taza', 'la', '☕', Kind.vessel, kGabinete),
  Item('plato', 'plato', 'el', '🍽️', Kind.vessel, kGabinete),
  Item('plato_hondo', 'plato hondo', 'el', '🍜', Kind.vessel, kGabinete),
];

final Map<String, Item> _byId = {for (final i in kItems) i.id: i};

Item? itemOf(String id) => _byId[id];

String dn(String id) => _byId[id]?.dn ?? id;

String emojiOf(String id) => _byId[id]?.emoji ?? '❔';

const Map<String, String> storeNames = {
  kRefri: 'Refrigerador',
  kAlacena: 'Alacena',
  kFrutero: 'Frutero y verduras',
  kCajon: 'Cajón de utensilios',
  kGabinete: 'Gabinete de ollas y platos',
  kGrifo: 'Lavaplatos',
};

List<Item> itemsIn(String store) => kItems.where((i) => i.store == store && i.id != 'manos').toList();
