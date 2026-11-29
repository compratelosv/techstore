/* legal.js — solo pinta el encabezado en las páginas legales */
import { mountHeader, toast, errMessage } from './core.js?v=c15f924a';

mountHeader({}).catch((err) => toast(errMessage(err), 'err'));
