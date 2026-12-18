%dw 2.0
/**
 * Funciones comunes de jira-sys-api (I-07 Salesforce - Jira Cloud).
 * Uso: import * from dwl::Common
 */

/** Enmascara un dato sensible dejando visibles los 3 ultimos caracteres. */
fun mask(value) = do {
    var v = (value default "") as String
    ---
    if (sizeOf(v) <= 3) "***"
    else (v[0 to -4] replace /./ with "*") ++ v[-3 to -1]
}

/**
 * Bloque meta de toda respuesta (exito y error).
 * Capa interna SYS: sin _clienteId (el consumidor es clientes-prc-api).
 */
fun buildMeta(rqDateTime, transactionId, version) = {
    "_msgId": uuid(),
    "_rqDateTime": rqDateTime default (now() as String {format: "yyyy-MM-dd'T'HH:mm:ss"}),
    "_transactionId": transactionId,
    "_version": version
}

fun errorInfo(status, code, title, detalle, parameter = null) =
    { status: status, code: code, title: title, detalle: detalle, parameter: parameter }

/**
 * Convierte un datetime al formato de Jira yyyy-MM-dd'T'HH:mm:ss.SSSZ
 * (ej. 2026-11-27T03:00:00.000-0300), I-07 4.3.2.
 * - Si el string trae offset (RFC 3339) se respeta.
 * - Si viene sin zona (formato Salesforce yyyy-MM-ddTHH:mm:ss) se asume America/Santiago.
 */
fun toJiraDateTime(value) = do {
    var v = (value default "") as String
    ---
    if (isEmpty(v))
        null
    else if (v matches /(?:[+-]\d{2}:?\d{2}|Z)$/)
        (v as DateTime) as String {format: "yyyy-MM-dd'T'HH:mm:ss.SSSZ"}
    else
        (v as DateTime {zone: "America/Santiago"}) as String {format: "yyyy-MM-dd'T'HH:mm:ss.SSSZ"}
}

/** Convierte texto plano a ADF (Atlassian Document Format: doc > paragraph > text), I-07 4.3.2. */
fun toAdf(text) = do {
    var t = (text default "") as String
    ---
    if (isEmpty(t))
        null
    else
        {
            'type': "doc",
            version: 1,
            content: [
                {
                    'type': "paragraph",
                    content: [
                        { 'type': "text", text: t }
                    ]
                }
            ]
        }
}

/** Arma el objeto Servicio Afectado (customfield_11556), I-07 4.3.2/4.3.5. */
fun buildServicioAfectado(nivel1, nivel2, nivel3) = do {
    var niveles = [nivel1, nivel2, nivel3] filter ($ != null)
    var path = joinBy(niveles, "/")
    var value = if (sizeOf(niveles) == 1) nivel1 else joinBy(niveles[-(sizeOf(niveles) - 1) to -1], "/")
    ---
    {
        path: path,
        value: value
    } ++ (if (sizeOf(niveles) >= 2) { firstLevelOption: niveles[0], secondLevelOption: niveles[1] } else { firstLevelOption: niveles[0] })
      ++ (if (sizeOf(niveles) >= 3) { thirdLevelOption: niveles[2] } else {})
}

/**
 * Traduce un APIKIT:BAD_REQUEST a 400 BAD_REQUEST (campo obligatorio o formato).
 * En la SYS las validaciones de negocio (422) se hacen en el orquestador.
 */
fun fromApikitBadRequest(description) = do {
    var desc = (description default "") as String
    var found = desc scan /(?:query|uri|header) parameter ([A-Za-z0-9_\-]+)/
    var param = if (isEmpty(found)) null else found[0][1]
    ---
    if (desc contains "Required")
        errorInfo(400, "BAD_REQUEST", "Falta un dato obligatorio.", "El campo " ++ (param default "indicado") ++ " es obligatorio.", param)
    else
        errorInfo(400, "BAD_REQUEST", "Dato con formato invalido.", "Revise el formato del campo " ++ (param default "indicado") ++ ".", param)
}

/**
 * Traduce la respuesta de error de Jira al catalogo I-07 (seccion 5.2).
 * El detalle de Jira no se reenvia: solo se clasifica.
 */
fun fromJiraError(jiraStatus) = do {
    var s = (jiraStatus default 500) as Number
    ---
    if (s == 404)
        errorInfo(404, "NOT_FOUND", "Ticket no encontrado.", "El ticket indicado no existe en Jira.", "issueKey")
    else if (s == 401)
        errorInfo(502, "ORIGIN_ERROR", "Error del sistema de origen.", "No fue posible autenticarse contra Jira. Contacte a soporte.")
    else if (s == 403)
        errorInfo(403, "FORBIDDEN", "Sin permisos.", "La cuenta de servicio de Jira no tiene permisos para la operacion solicitada.")
    else if (s == 429)
        errorInfo(502, "ORIGIN_ERROR", "Error del sistema de origen.", "Jira limito la cantidad de solicitudes. Intente nuevamente en unos minutos.")
    else
        errorInfo(502, "ORIGIN_ERROR", "Error del sistema de origen.", "Jira informo un problema al procesar la solicitud.")
}
