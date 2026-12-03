/* legal.js — solo pinta el encabezado en las páginas legales */
import { mountHeader, toast, errMessage } from './core.js?v=765845e7';

mountHeader({}).catch((err) => toast(errMessage(err), 'err'));
