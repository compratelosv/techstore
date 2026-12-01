/* legal.js — solo pinta el encabezado en las páginas legales */
import { mountHeader, toast, errMessage } from './core.js?v=b480b79c';

mountHeader({}).catch((err) => toast(errMessage(err), 'err'));
