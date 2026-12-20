function gfix --description 'Fixup staged changes into a prev commit'
    set --local rev (git log --oneline | fzf --no-sort --reverse --preview 'echo {} | awk \'{print $1}\' | xargs git show --color=always' | awk '{print $1}')
    if test -z "$rev"
        return 0
    end

    git commit --fixup $rev
    git rebase --autostash --autosquash --interactive "$rev^"
end
