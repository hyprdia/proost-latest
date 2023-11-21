import * as child_process from 'child_process';
import * as path from 'path';
import {
	commands,
	ExtensionContext,
	window,
	workspace,
	WorkspaceConfiguration
} from 'vscode';
import {
    LanguageClient,
	LanguageClientOptions,
	ServerOptions,
} from "vscode-languageclient/node";

let client: LanguageClient | null = null;

export async function activate(context: ExtensionContext): Promise<void> {

	console.log('Congratulations, your extension "proost-lsp" is now active!');

	let disposable = commands.registerCommand('proost-lsp.restartServer', () => {
		client?.restart();
	});

	context.subscriptions.push(disposable);

	return startClient(context).catch((e) => {
		console.log(e);
	});
}

export async function deactivate(): Promise<void> {
	return client?.stop();
}

async function startClient(context: ExtensionContext) {
	const config = workspace.getConfiguration("proost-lsp");
	const serverCommand = getServer(config);
	
	const run = {
		command: serverCommand,
		options: {
			env: Object.assign({}, process.env, {
				// eslint-disable-next-line @typescript-eslint/naming-convention
				RUST_BACKTRACE: 1
			})
		}
	};

	const serverOptions: ServerOptions = {
		run,
		debug: run
	};

	const clientOptions: LanguageClientOptions = {
		documentSelector: [{ scheme: "file", language: "madelaine" }],
		initializationOptions: config
	};

	client = new LanguageClient("proost-lsp", serverOptions, clientOptions);

	return client.start();
}

function getServer(config: WorkspaceConfiguration): string {
	const givenPath = config.get<string>("serverPath");

	if (givenPath !== undefined) {
		const validation = validateServer(givenPath);
		if (validation.valid) {
			return givenPath;
		} else {
			throw new Error(`\`proost-lsp.serverPath\` (${givenPath}) does not point to a valid proost-LSP binary:\n${validation.message}`);
		}
	} else {
		throw new Error(`\`proost-lsp.serverPath\` (${givenPath}) is illed-formed`);
	}
}

function validateServer(path: string): { valid: true } | { valid: false, message: string} {
	try {
		const result = child_process.spawnSync(path);
		if (result.status === 0) {
			return { valid: true };
		} else {
			const statusMessage = result.status !== null ? [`return status: ${result.status}`] : [];
			const errorMessage = result.error?.message !== undefined ? [`error: ${result.error.message}`] : [];
			const message = `Failed to launch "${path}"\n\t${[statusMessage, errorMessage].flat().join("\n\t")}`;
			return { valid: false, message };
		}
	} catch (e) {
		return { valid: false, message: JSON.stringify(e) };
	}
}