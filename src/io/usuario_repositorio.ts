import type { Usuario } from "../tools/auth";
import {
  buscarUsuarioPorCorreo,
  buscarUsuarioPorId,
  insertarUsuario,
  listarUsuarios,
} from "./db";

export interface IUsuarioRepositorio {
  buscarPorCorreo(correo: string): Promise<Usuario | null>;
  buscarPorId(id: string): Promise<Usuario | null>;
  guardar(usuario: Usuario): Promise<void>;
  listarTodos(): Promise<readonly Usuario[]>;
}

export class SqliteUsuarioRepositorio implements IUsuarioRepositorio {
  async buscarPorCorreo(correo: string): Promise<Usuario | null> {
    return buscarUsuarioPorCorreo(correo);
  }

  async buscarPorId(id: string): Promise<Usuario | null> {
    return buscarUsuarioPorId(id);
  }

  async guardar(usuario: Usuario): Promise<void> {
    const existente = buscarUsuarioPorId(usuario.id);
    if (!existente) {
      insertarUsuario(usuario);
    }
  }

  async listarTodos(): Promise<readonly Usuario[]> {
    return listarUsuarios();
  }
}

export const usuarioRepositorio: IUsuarioRepositorio = new SqliteUsuarioRepositorio();
