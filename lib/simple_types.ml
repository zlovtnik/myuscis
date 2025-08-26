(** API Error types *)
type api_error = 
  | NetworkError of string
  | AuthError of string  
  | ParseError of string
  | HttpError of int * string
  [@@deriving show]

(** OAuth Token Response *)
type token_response = {
  access_token: string;
  token_type: string;
  expires_in: int option;
  scope: string option;
} [@@deriving show, yojson]

(** API Configuration *)
type config = {
  base_url: string;
  client_id: string;
  client_secret: string;
  timeout: float;
} [@@deriving show]

(** HTTP Method *)
type http_method = GET | POST | PUT | DELETE | PATCH
  [@@deriving show]

(** Request builder *)
type 'a request = {
  method_: http_method;
  endpoint: string;
  headers: (string * string) list;
  body: string option;
  decoder: Yojson.Safe.t -> ('a, api_error) result;
}

(** Response type *)
type 'a response = ('a, api_error) result Lwt.t
