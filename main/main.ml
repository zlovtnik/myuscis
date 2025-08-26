open Myuscis

(** Load environment variables *)
let load_env_file filename =
  let ic = open_in filename in
  let read_lines _acc =
    let rec loop acc =
      try
        let line = input_line ic in
        let trimmed = String.trim line in
        if String.length trimmed > 0 && not (String.starts_with ~prefix:"#" trimmed) then
          match String.split_on_char '=' trimmed with
          | [key; value] -> loop ((String.trim key, String.trim value) :: acc)
          | _ -> loop acc
        else loop acc
      with End_of_file ->
        close_in ic;
        List.rev acc
    in
    loop []
  in
  read_lines []

let get_env_var env_vars key =
  match List.assoc_opt key env_vars with
  | Some value -> value
  | None -> failwith (Printf.sprintf "Environment variable %s not found" key)

(** Example: Get OAuth access token *)
let example_get_token config =
  Printf.printf "🔐 Requesting OAuth access token...\n%!";
  
  Lwt.bind (Uscis_client.Client.get_access_token config) (function
  | Ok token ->
    Printf.printf "✅ Token received successfully!\n";
    Printf.printf "   Access Token: %s\n" (String.sub token.access_token 0 10 ^ "...");
    Printf.printf "   Token Type: %s\n" token.token_type;
    (match token.expires_in with
     | Some expires -> Printf.printf "   Expires In: %d seconds\n" expires
     | None -> Printf.printf "   Expires In: Not specified\n");
    (match token.scope with
     | Some scope -> Printf.printf "   Scope: %s\n" scope
     | None -> Printf.printf "   Scope: Not specified\n");
    Lwt.return (Ok token)
  | Error e ->
    Printf.printf "❌ Failed to get token: %s\n" (Types.show_api_error e);
    Lwt.return (Error e))

(** Example: Building custom requests *)
let example_custom_request _config =
  Printf.printf "\n🔨 Building custom request...\n%!";
  
  let custom_decoder json =
    try
      Ok (Yojson.Safe.to_string json)
    with
    | exn -> Error (Types.ParseError (Printexc.to_string exn))
  in
  
  let request = Uscis_client.Client.build_request 
    ~headers:[("Content-Type", "application/x-www-form-urlencoded")]
    ~body:(Some "grant_type=client_credentials")
    Types.POST "/oauth/accesstoken" custom_decoder
  in
  
  Printf.printf "✅ Request built successfully!\n";
  Printf.printf "   Method: %s\n" (Types.show_http_method request.method_);
  Printf.printf "   Endpoint: %s\n" request.endpoint;
  Printf.printf "   Headers: %s\n" (String.concat "; " (List.map (fun (k,v) -> k ^ "=" ^ v) request.headers));
  Lwt.return (Ok "Request built successfully")

(** Main function demonstrating various features *)
let main () =
  Printf.printf "🚀 USCIS API Client Example\n";
  Printf.printf "============================\n\n";
  
  try
    (* Load configuration from .env file *)
    let env_vars = load_env_file ".env" in
    let client_id = get_env_var env_vars "CLIENT_ID" in
    let client_secret = get_env_var env_vars "CLIENT_SECRET" in
    
    let config = Uscis_client.Client.create_config 
      ~client_id 
      ~client_secret 
      ~base_url:"https://api-int.uscis.gov"
      ~timeout:30.0 
      () 
    in
    
    Printf.printf "📋 Configuration loaded:\n";
    Printf.printf "   Base URL: %s\n" config.base_url;
    Printf.printf "   Client ID: %s\n" client_id;
    Printf.printf "   Timeout: %.1f seconds\n\n" config.timeout;
    
    (* Run examples sequentially *)
    Lwt.bind (example_get_token config) (fun _ ->
    Lwt.bind (example_custom_request config) (fun _ ->
    
    Printf.printf "\n🎉 All examples completed!\n";
    Lwt.return ()))
    
  with
  | Failure msg ->
    Printf.printf "❌ Configuration error: %s\n" msg;
    Printf.printf "💡 Make sure you have a .env file with CLIENT_ID and CLIENT_SECRET\n";
    Lwt.return ()
  | exn ->
    Printf.printf "❌ Unexpected error: %s\n" (Printexc.to_string exn);
    Lwt.return ()

(* Entry point *)
let () = Lwt_main.run (main ())
