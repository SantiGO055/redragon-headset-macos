#include <stdbool.h>
// FU13 de la C-Media 0d8c:0012 (retorno mic -> auriculares)
bool uac_get(int *mute, double *db);
bool uac_set_mute(int mute);
bool uac_set_db(double db);
// llama cb cuando la placa se conecta o desconecta (en el run loop principal)
void uac_watch(void (*cb)(void));
