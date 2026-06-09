import { DataTypes } from 'sequelize';
import sequelize from '../config/database.js';

// ── USUARIO ────────────────────────────────────────────────
export const Usuario = sequelize.define('Usuario', {
  id:       { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  nombre:   { type: DataTypes.STRING, allowNull: false },
  email:    { type: DataTypes.STRING, allowNull: false, unique: true },
  password: { type: DataTypes.STRING, allowNull: false },
  telefono: { type: DataTypes.STRING },
  rol:      { type: DataTypes.ENUM('CLIENTE', 'CONDUCTOR'), allowNull: false },
  activo:   { type: DataTypes.BOOLEAN, defaultValue: true },
}, { tableName: 'usuarios' });

// ── CONDUCTOR ──────────────────────────────────────────────
export const Conductor = sequelize.define('Conductor', {
  id:                   { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  urlLicencia:          { type: DataTypes.STRING },
  urlSeguro:            { type: DataTypes.STRING },
  urlVtv:               { type: DataTypes.STRING },
  urlAntecedentes:      { type: DataTypes.STRING },
  estadoVerificacion:   { type: DataTypes.ENUM('PENDIENTE', 'APROBADO', 'RECHAZADO'), defaultValue: 'PENDIENTE' },
  calificacionPromedio: { type: DataTypes.FLOAT, defaultValue: 0 },
  totalViajes:          { type: DataTypes.INTEGER, defaultValue: 0 },
  disponible:           { type: DataTypes.BOOLEAN, defaultValue: false },
  latitudActual:        { type: DataTypes.FLOAT },
  longitudActual:       { type: DataTypes.FLOAT },
}, { tableName: 'conductores' });

// ── VEHICULO ───────────────────────────────────────────────
export const Vehiculo = sequelize.define('Vehiculo', {
  id:           { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  tipo:         { type: DataTypes.ENUM('FURGON', 'CAMIONETA', 'CAMION_PEQUENO'), allowNull: false },
  marca:        { type: DataTypes.STRING, allowNull: false },
  modelo:       { type: DataTypes.STRING, allowNull: false },
  año:          { type: DataTypes.INTEGER },
  patente:      { type: DataTypes.STRING },
  capacidadKg:  { type: DataTypes.FLOAT },
  capacidadM3:  { type: DataTypes.FLOAT },
  activo:       { type: DataTypes.BOOLEAN, defaultValue: true },
}, { tableName: 'vehiculos' });

// ── VIAJE ──────────────────────────────────────────────────
export const Viaje = sequelize.define('Viaje', {
  id:               { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  origenDireccion:  { type: DataTypes.STRING },
  origenLatitud:    { type: DataTypes.FLOAT },
  origenLongitud:   { type: DataTypes.FLOAT },
  destinoDireccion: { type: DataTypes.STRING },
  destinoLatitud:   { type: DataTypes.FLOAT },
  destinoLongitud:  { type: DataTypes.FLOAT },
  categoriaCarga:   { type: DataTypes.ENUM('MUEBLES','ELECTRODOMESTICOS','MATERIALES_CONSTRUCCION','MUDANZA','PAQUETES_GRANDES','OTRO') },
  descripcionCarga: { type: DataTypes.TEXT },
  fotosUrl:         { type: DataTypes.TEXT,  // JSON array guardado como texto
    get() { const v = this.getDataValue('fotosUrl'); return v ? JSON.parse(v) : []; },
    set(v) { this.setDataValue('fotosUrl', JSON.stringify(v)); }
  },
  distanciaKm:      { type: DataTypes.FLOAT },
  precioEstimado:   { type: DataTypes.FLOAT },
  precioFinal:      { type: DataTypes.FLOAT },
  estado:           { type: DataTypes.ENUM('PENDIENTE','ACEPTADO','EN_CURSO','COMPLETADO','CANCELADO'), defaultValue: 'PENDIENTE' },
  urlFotoEntrega:   { type: DataTypes.STRING },
  firmaReceptor:    { type: DataTypes.TEXT },
  fechaInicio:      { type: DataTypes.DATE },
  fechaFin:         { type: DataTypes.DATE },
}, { tableName: 'viajes' });

// ── CALIFICACION ───────────────────────────────────────────
export const Calificacion = sequelize.define('Calificacion', {
  id:                          { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
  estrellasClienteAConductor:  { type: DataTypes.INTEGER },
  comentarioCliente:           { type: DataTypes.STRING },
  estrellasCondutorACliente:   { type: DataTypes.INTEGER },
  comentarioConductor:         { type: DataTypes.STRING },
}, { tableName: 'calificaciones' });

// ── RELACIONES ─────────────────────────────────────────────
// Un usuario puede ser conductor
Conductor.belongsTo(Usuario, { foreignKey: 'usuarioId' });
Usuario.hasOne(Conductor,    { foreignKey: 'usuarioId' });

// Un conductor tiene vehículos
Vehiculo.belongsTo(Conductor, { foreignKey: 'conductorId' });
Conductor.hasMany(Vehiculo,   { foreignKey: 'conductorId' });

// Un viaje tiene cliente, conductor y vehículo
Viaje.belongsTo(Usuario,   { as: 'cliente',   foreignKey: 'clienteId' });
Viaje.belongsTo(Conductor, { as: 'conductor', foreignKey: 'conductorId' });
Viaje.belongsTo(Vehiculo,  { as: 'vehiculo',  foreignKey: 'vehiculoId' });

// Una calificación pertenece a un viaje
Calificacion.belongsTo(Viaje, { foreignKey: 'viajeId' });
Viaje.hasOne(Calificacion,    { foreignKey: 'viajeId' });

export default { Usuario, Conductor, Vehiculo, Viaje, Calificacion };
