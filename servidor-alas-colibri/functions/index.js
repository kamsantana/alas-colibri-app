const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

exports.registrarCasoSeguro = functions.https.onCall(async (data, context) => {
  try {
    // CAPTURA PROFUNDA: Si Flutter envió los datos envueltos en otro objeto 'data', los extraemos de ahí, si no, de la raíz.
    const payload = (data && data.data) ? data.data : data;

    // 1. SANEAMIENTO DE DATOS usando el payload unificado
    const nuevoCaso = {
      nombre: (payload && payload.nombre) ? payload.nombre.trim() : "Sin Nombre",
      cedula: (payload && payload.cedula) ? payload.cedula.replace(/[^0-9]/g, "") : "0000000000",
      codigo_caso: (payload && payload.codigo_caso) ? payload.codigo_caso.trim() : "S-C",
      registradoPor: "operador_local@alascolibri.org",
      fecha_registro: new Date().toISOString() 
    };

    // 2. PERSISTENCIA DIRECTA
    await admin.firestore().collection("casos").add(nuevoCaso);
    
    return { 
      status: "success", 
      message: "✓ Caso guardado bajo auditoría del servidor correctamente." 
    };

  } catch (error) {
    console.error("Error detallado en la función:", error);
    throw new functions.https.HttpsError("internal", error.message);
  }
});