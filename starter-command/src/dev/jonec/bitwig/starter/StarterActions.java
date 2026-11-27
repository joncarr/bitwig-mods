package dev.jonec.bitwig.starter;

import bml.actions.ActionProvider;
import bml.actions.Actions;
import bml.api.Bml;

public final class StarterActions implements ActionProvider {
    @Override
    public void declare(Actions actions) {
        actions.action("starter_command_hello", "Starter Hello")
               .onRun(context -> Bml.mod("starter-command").log("Hello from your Bitwig starter mod."));
    }
}
