/* legal.js — solo pinta el encabezado en las páginas legales */
import { mountHeader, toast, errMessage } from './core.js?v=d22a67b6';

mountHeader({}).catch((err) => toast(errMessage(err), 'err'));
